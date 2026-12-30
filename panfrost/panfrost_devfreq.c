// SPDX-License-Identifier: GPL-2.0
/* Copyright 2019 Collabora ltd. */
/*
 * RG52 Mini (RK3562, Rockchip BSP 5.10): the OPP table of this SoC is the
 * vendor's - "rockchip,supported-hw", per-chip voltage columns, PVTPLL
 * calibration - so it is set up with rockchip_init_opp_table() and switched
 * with a set_opp helper, the way the vendor's kbase does it.  The GPU clock is
 * an SCMI clock that runs off a PVTPLL inside the GPU's power domain: it is
 * parked at 300 MHz before the domain goes off and put back after it is on.
 */

#include <linux/clk.h>
#include <linux/clk-provider.h>
#include <linux/devfreq.h>
#include <linux/devfreq_cooling.h>
#include <linux/of.h>
#include <linux/platform_device.h>
#include <linux/pm_opp.h>
#include <linux/pm_runtime.h>
#include <linux/regulator/consumer.h>

#include "panfrost_device.h"
#include "panfrost_devfreq.h"

#define PANFROST_RK_POWER_DOWN_FREQ	300000000

static struct devfreq_simple_ondemand_data panfrost_ondemand_data;

static void panfrost_devfreq_update_utilization(struct panfrost_devfreq *pfdevfreq)
{
	ktime_t now, last;

	now = ktime_get();
	last = pfdevfreq->time_last_update;

	if (pfdevfreq->busy_count > 0)
		pfdevfreq->busy_time += ktime_sub(now, last);
	else
		pfdevfreq->idle_time += ktime_sub(now, last);

	pfdevfreq->time_last_update = now;
}

/* Voltage, then clock when going up; clock, then voltage when going down. */
static int panfrost_rk_opp_helper(struct dev_pm_set_opp_data *data)
{
	struct device *dev = data->dev;
	struct dev_pm_opp_supply *old_vdd = &data->old_opp.supplies[0];
	struct dev_pm_opp_supply *new_vdd = &data->new_opp.supplies[0];
	struct regulator *vdd_reg = data->regulators[0];
	struct clk *clk = data->clk;
	struct panfrost_device *pfdev = dev_get_drvdata(dev);
	struct rockchip_opp_info *opp_info = &pfdev->pfdevfreq.opp_info;
	unsigned long old_freq = data->old_opp.rate;
	unsigned long new_freq = data->new_opp.rate;
	bool is_set_rm = true;
	bool is_set_clk = true;
	u32 target_rm = UINT_MAX;
	int ret;

	/* Powered down: the clock is parked, it gets its rate at power-up. */
	if (!pm_runtime_active(dev)) {
		is_set_rm = false;
		if (opp_info->scmi_clk)
			is_set_clk = false;
	}

	ret = clk_bulk_prepare_enable(opp_info->num_clks, opp_info->clks);
	if (ret) {
		dev_err(dev, "failed to enable opp clks\n");
		return ret;
	}
	rockchip_get_read_margin(dev, opp_info, new_vdd->u_volt, &target_rm);

	dev_dbg(dev, "switching OPP: %lu Hz --> %lu Hz\n", old_freq, new_freq);
	if (new_freq >= old_freq) {
		rockchip_set_intermediate_rate(dev, opp_info, clk, old_freq,
					       new_freq, true, is_set_clk);
		ret = regulator_set_voltage(vdd_reg, new_vdd->u_volt, INT_MAX);
		if (ret) {
			dev_err(dev, "failed to set volt %lu uV\n",
				new_vdd->u_volt);
			goto restore_voltage;
		}
		rockchip_set_read_margin(dev, opp_info, target_rm, is_set_rm);
		if (is_set_clk && clk_set_rate(clk, new_freq)) {
			ret = -EINVAL;
			dev_err(dev, "failed to set clk rate\n");
			goto restore_rm;
		}
	} else {
		rockchip_set_intermediate_rate(dev, opp_info, clk, old_freq,
					       new_freq, false, is_set_clk);
		rockchip_set_read_margin(dev, opp_info, target_rm, is_set_rm);
		if (is_set_clk && clk_set_rate(clk, new_freq)) {
			ret = -EINVAL;
			dev_err(dev, "failed to set clk rate\n");
			goto restore_rm;
		}
		ret = regulator_set_voltage(vdd_reg, new_vdd->u_volt, INT_MAX);
		if (ret) {
			dev_err(dev, "failed to set volt %lu uV\n",
				new_vdd->u_volt);
			goto restore_freq;
		}
	}

	clk_bulk_disable_unprepare(opp_info->num_clks, opp_info->clks);

	return 0;

restore_freq:
	if (is_set_clk && clk_set_rate(clk, old_freq))
		dev_err(dev, "failed to restore old-freq %lu Hz\n", old_freq);
restore_rm:
	rockchip_get_read_margin(dev, opp_info, old_vdd->u_volt, &target_rm);
	rockchip_set_read_margin(dev, opp_info, opp_info->target_rm, is_set_rm);
restore_voltage:
	if (old_vdd->u_volt)
		regulator_set_voltage(vdd_reg, old_vdd->u_volt, INT_MAX);
	clk_bulk_disable_unprepare(opp_info->num_clks, opp_info->clks);

	return ret;
}

static int panfrost_devfreq_target(struct device *dev, unsigned long *freq,
				   u32 flags)
{
	struct panfrost_device *pfdev = dev_get_drvdata(dev);
	struct dev_pm_opp *opp;
	int err;

	opp = devfreq_recommended_opp(dev, freq, flags);
	if (IS_ERR(opp))
		return PTR_ERR(opp);
	dev_pm_opp_put(opp);

	if (*freq == pfdev->pfdevfreq.current_frequency)
		return 0;

	err = dev_pm_opp_set_rate(dev, *freq);
	if (err)
		return err;

	pfdev->pfdevfreq.current_frequency = *freq;

	return 0;
}

static void panfrost_devfreq_reset(struct panfrost_devfreq *pfdevfreq)
{
	pfdevfreq->busy_time = 0;
	pfdevfreq->idle_time = 0;
	pfdevfreq->time_last_update = ktime_get();
}

static int panfrost_devfreq_get_dev_status(struct device *dev,
					   struct devfreq_dev_status *status)
{
	struct panfrost_device *pfdev = dev_get_drvdata(dev);
	struct panfrost_devfreq *pfdevfreq = &pfdev->pfdevfreq;
	unsigned long irqflags;

	status->current_frequency = pfdevfreq->current_frequency;

	spin_lock_irqsave(&pfdevfreq->lock, irqflags);

	panfrost_devfreq_update_utilization(pfdevfreq);

	status->total_time = ktime_to_ns(ktime_add(pfdevfreq->busy_time,
						   pfdevfreq->idle_time));

	status->busy_time = ktime_to_ns(pfdevfreq->busy_time);

	panfrost_devfreq_reset(pfdevfreq);

	spin_unlock_irqrestore(&pfdevfreq->lock, irqflags);

	return 0;
}

static int panfrost_devfreq_get_cur_freq(struct device *dev, unsigned long *freq)
{
	struct panfrost_device *pfdev = dev_get_drvdata(dev);

	*freq = pfdev->pfdevfreq.current_frequency;

	return 0;
}

static struct devfreq_dev_profile panfrost_devfreq_profile = {
	.polling_ms = 50, /* ~3 frames */
	.target = panfrost_devfreq_target,
	.get_dev_status = panfrost_devfreq_get_dev_status,
	.get_cur_freq = panfrost_devfreq_get_cur_freq,
};

int panfrost_devfreq_init(struct panfrost_device *pfdev)
{
	int ret;
	struct dev_pm_opp *opp;
	unsigned long cur_freq;
	struct device *dev = &pfdev->pdev->dev;
	struct devfreq *devfreq;
	struct opp_table *opp_table;
	struct thermal_cooling_device *cooling;
	struct panfrost_devfreq *pfdevfreq = &pfdev->pfdevfreq;

	spin_lock_init(&pfdevfreq->lock);

	opp_table = dev_pm_opp_set_regulators(dev, pfdev->comp->supply_names,
					      pfdev->comp->num_supplies);
	if (IS_ERR(opp_table)) {
		ret = PTR_ERR(opp_table);
		/* Continue if the optional regulator is missing */
		if (ret != -ENODEV) {
			DRM_DEV_ERROR(dev, "Couldn't set OPP regulators\n");
			goto err_fini;
		}
	} else {
		pfdevfreq->regulators_opp_table = opp_table;

		opp_table = dev_pm_opp_register_set_opp_helper(dev,
						panfrost_rk_opp_helper);
		if (IS_ERR(opp_table)) {
			ret = PTR_ERR(opp_table);
			DRM_DEV_ERROR(dev, "Couldn't register the OPP helper\n");
			goto err_fini;
		}
		pfdevfreq->helper_opp_table = opp_table;
	}

	ret = rockchip_init_opp_table(dev, &pfdevfreq->opp_info,
				      "gpu_leakage", "mali");
	if (ret) {
		/* Optional, continue without devfreq */
		if (ret == -ENOENT || ret == -ENODEV)
			ret = 0;
		goto err_fini;
	}
	pfdevfreq->opp_of_table_added = true;

	if (strstr(__clk_get_name(pfdev->clock), "scmi"))
		pfdevfreq->opp_info.scmi_clk = pfdev->clock;

	panfrost_devfreq_reset(pfdevfreq);

	cur_freq = clk_get_rate(pfdev->clock);

	opp = devfreq_recommended_opp(dev, &cur_freq, 0);
	if (IS_ERR(opp)) {
		ret = PTR_ERR(opp);
		goto err_fini;
	}

	panfrost_devfreq_profile.initial_freq = cur_freq;
	pfdevfreq->current_frequency = cur_freq;
	dev_pm_opp_put(opp);

	panfrost_ondemand_data.upthreshold = 40;
	panfrost_ondemand_data.downdifferential = 10;
	of_property_read_u32(dev->of_node, "upthreshold",
			     &panfrost_ondemand_data.upthreshold);
	of_property_read_u32(dev->of_node, "downdifferential",
			     &panfrost_ondemand_data.downdifferential);

	devfreq = devm_devfreq_add_device(dev, &panfrost_devfreq_profile,
					  DEVFREQ_GOV_SIMPLE_ONDEMAND,
					  &panfrost_ondemand_data);
	if (IS_ERR(devfreq)) {
		DRM_DEV_ERROR(dev, "Couldn't initialize GPU devfreq\n");
		ret = PTR_ERR(devfreq);
		goto err_fini;
	}
	pfdevfreq->devfreq = devfreq;

	cooling = of_devfreq_cooling_register(dev->of_node, devfreq);
	if (IS_ERR(cooling))
		DRM_DEV_INFO(dev, "Failed to register cooling device\n");
	else
		pfdevfreq->cooling = cooling;

	dev_info(dev, "devfreq: %lu Hz at start, scmi clock %s\n", cur_freq,
		 pfdevfreq->opp_info.scmi_clk ? "yes" : "no");

	return 0;

err_fini:
	panfrost_devfreq_fini(pfdev);
	return ret;
}

void panfrost_devfreq_fini(struct panfrost_device *pfdev)
{
	struct panfrost_devfreq *pfdevfreq = &pfdev->pfdevfreq;

	if (pfdevfreq->cooling) {
		devfreq_cooling_unregister(pfdevfreq->cooling);
		pfdevfreq->cooling = NULL;
	}

	if (pfdevfreq->opp_of_table_added) {
		rockchip_uninit_opp_table(&pfdev->pdev->dev,
					  &pfdevfreq->opp_info);
		pfdevfreq->opp_of_table_added = false;
	}

	if (pfdevfreq->helper_opp_table) {
		dev_pm_opp_unregister_set_opp_helper(pfdevfreq->helper_opp_table);
		pfdevfreq->helper_opp_table = NULL;
	}

	if (pfdevfreq->regulators_opp_table) {
		dev_pm_opp_put_regulators(pfdevfreq->regulators_opp_table);
		pfdevfreq->regulators_opp_table = NULL;
	}
}

void panfrost_devfreq_resume(struct panfrost_device *pfdev)
{
	struct panfrost_devfreq *pfdevfreq = &pfdev->pfdevfreq;

	if (!pfdevfreq->devfreq)
		return;

	panfrost_devfreq_reset(pfdevfreq);

	devfreq_resume_device(pfdevfreq->devfreq);
}

void panfrost_devfreq_suspend(struct panfrost_device *pfdev)
{
	struct panfrost_devfreq *pfdevfreq = &pfdev->pfdevfreq;

	if (!pfdevfreq->devfreq)
		return;

	devfreq_suspend_device(pfdevfreq->devfreq);
}

/* The power domain is on again: give the SCMI clock its rate back. */
void panfrost_devfreq_rk_power_on(struct panfrost_device *pfdev)
{
	struct panfrost_devfreq *pfdevfreq = &pfdev->pfdevfreq;
	struct rockchip_opp_info *opp_info = &pfdevfreq->opp_info;

	if (!opp_info->scmi_clk || !pfdevfreq->current_frequency)
		return;

	if (clk_bulk_prepare_enable(opp_info->num_clks, opp_info->clks)) {
		dev_err(pfdev->dev, "failed to enable opp clks\n");
		return;
	}
	if (opp_info->data && opp_info->data->set_read_margin)
		opp_info->data->set_read_margin(pfdev->dev, opp_info,
						opp_info->target_rm);
	if (clk_set_rate(opp_info->scmi_clk, pfdevfreq->current_frequency))
		dev_err(pfdev->dev, "failed to restore clk rate\n");
	clk_bulk_disable_unprepare(opp_info->num_clks, opp_info->clks);
}

/* The power domain is about to go off: park the SCMI clock. */
void panfrost_devfreq_rk_power_off(struct panfrost_device *pfdev)
{
	struct rockchip_opp_info *opp_info = &pfdev->pfdevfreq.opp_info;

	if (!opp_info->scmi_clk)
		return;

	if (clk_set_rate(opp_info->scmi_clk, PANFROST_RK_POWER_DOWN_FREQ))
		dev_err(pfdev->dev, "failed to set power down rate\n");
	opp_info->current_rm = UINT_MAX;
}

void panfrost_devfreq_record_busy(struct panfrost_devfreq *pfdevfreq)
{
	unsigned long irqflags;

	if (!pfdevfreq->devfreq)
		return;

	spin_lock_irqsave(&pfdevfreq->lock, irqflags);

	panfrost_devfreq_update_utilization(pfdevfreq);

	pfdevfreq->busy_count++;

	spin_unlock_irqrestore(&pfdevfreq->lock, irqflags);
}

void panfrost_devfreq_record_idle(struct panfrost_devfreq *pfdevfreq)
{
	unsigned long irqflags;

	if (!pfdevfreq->devfreq)
		return;

	spin_lock_irqsave(&pfdevfreq->lock, irqflags);

	panfrost_devfreq_update_utilization(pfdevfreq);

	WARN_ON(--pfdevfreq->busy_count < 0);

	spin_unlock_irqrestore(&pfdevfreq->lock, irqflags);
}
