'use strict';
// A single QuickJS context. Only exposes drawing, user input and ES callbacks.
let now=0, dirty=true, currentPower=null, statusData={};
const performance={now:()=>now},matchMedia=()=>({matches:false});
function requestAnimationFrame(){dirty=true;return 1}
function argb(color,opacity=1){
 let rgb,a=1;
 if(color.startsWith('#')){
  let s=color.slice(1);if(s.length<5)s=[...s].map(x=>x+x).join('');
  rgb=parseInt(s.slice(0,6),16);if(s.length>6)a=parseInt(s.slice(6),16)/255
 }else{
  const nums=color.slice(color.indexOf('(')+1,-1).split(',').map(Number);
  rgb=(nums[0]<<16)|(nums[1]<<8)|nums[2];a=nums[3]??1
 }
 return ((Math.round(255*opacity*a)<<24)|rgb)>>>0
}
class Path2D{
 constructor(s=''){this.d=s}
 roundRect(x,y,w,h,r){
  r=Math.min(w/2,h/2,r);
  this.d='M'+(x+r)+' '+y+'h'+(w-2*r)+'q'+r+' 0 '+r+' '+r+'v'+(h-2*r)+'q0 '+r+' '+(-r)+' '+r+'h'+(2*r-w)+'q'+(-r)+' 0 '+(-r)+' '+(-r)+'v'+(2*r-h)+'q0 '+(-r)+' '+r+' '+(-r)+'Z'
 }
 arc(x,y,r){this.d='M'+(x-r)+' '+y+'a'+r+' '+r+' 0 1 1 '+(r*2)+' 0a'+r+' '+r+' 0 1 1 '+(-2*r)+' 0Z'}
}
function gradient(...args){return {args,addColorStop(x,c){args.push(x,argb(c))}}}
class Context{
 constructor(obj){
  this.obj=obj;this.stack=[];this.lineWidth=1;this.globalAlpha=1;
  this.lineCap='butt';this.shadowBlur=this.shadowOffsetY=0;this.shadowColor='#0000';
  this.fillStyle=this.strokeStyle='#000';this.textAlign='left';this.font='500 12px Tektur'
 }
 act(k,...a){return _draw(k,this.obj,...a)}
 save(){const {obj,stack,...s}=this;stack.push(s);this.act(2)}
 restore(){Object.assign(this,this.stack.pop());this.act(3)}
 translate(x,y){this.act(4,x,y)}
 scale(x,y){this.act(5,x,y)}
 rotate(r){this.act(6,r)}
 setTransform(...p){this.act(7,...p)}
 transform(...p){this.act(8,...p)}
 beginPath(){}
 rect(...p){this.clipRect=p}
 clip(p){if(p)this.act(14,p.d);else this.act(9,...this.clipRect)}
 drawImage(im,x,y,w,h){this.act(10,im.obj,x,y,w,h,this.globalAlpha)}
 createLinearGradient(...p){return gradient(1,...p)}
 createRadialGradient(x,y,r,X,Y,R){return gradient(2,X,Y,R,0)}
 paint(s,c,w){
  if(this.shadowBlur)this.act(13,s,w,argb(this.shadowColor,this.globalAlpha),this.shadowBlur,this.shadowOffsetY/ratio,this.lineCap==='round'?1:0);
  this.act(13,s,w,argb(c.args?'#fff':c,this.globalAlpha),0,0,this.lineCap==='round'?1:0,...(c.args||[]))
 }
 fill(p){this.paint(p.d,this.fillStyle,0)}
 stroke(p){this.paint(p.d,this.strokeStyle,this.lineWidth)}
 fillRect(x,y,w,h){if(w&&h)this.paint('M'+x+' '+y+'h'+w+'v'+h+'h'+(-w)+'Z',this.fillStyle,0)}
 face(){const [wt,size]=this.font.split(' ');return [parseFloat(size),wt<495?0:wt<590?1:wt<680?2:3]}
 measureText(s){return {width:this.act(11,String(s),...this.face())}}
 fillText(s,x,y,max=5000){this.act(12,String(s),...this.face(),argb(this.fillStyle,this.globalAlpha),x,y,max,({left:0,center:.5,right:1})[this.textAlign]||0)}
}
class Canvas {
 constructor(main=false){this.main=main;this.width=1280;this.height=720}
 getContext(){this.obj=_draw(0,this.width,this.height,+this.main);return new Context(this.obj)}
 setAttribute(){}
 focus(){}
}
class Image{
 set src(s){this.obj=_draw(1,s);this.naturalWidth=this.obj.w;this.naturalHeight=this.obj.h;this.complete=true}
}
const screenCanvas=new Canvas(true),screenContext=screenCanvas.getContext(),output={};
const input={style:{},hidden:true,maxLength:64,value:'',selectionStart:0,selectionEnd:0,focus(){},select(){this.selectionStart=0;this.selectionEnd=this.value.length},setAttribute(){},setRangeText(s,a,b){this.value=this.value.slice(0,a)+s+this.value.slice(b);this.selectionStart=this.selectionEnd=a+s.length}};
const document={createElement:()=>new Canvas(),querySelector:()=>input,documentElement:{}};
const localStorage={getItem:()=>_host('read'),setItem:(k,v)=>_host('save',v)};
const platforms=Object.create(null),catalog=[],appGames=[];


const languages=['Русский','English','Українська','Deutsch','Polski','Español','Français','Português','Čeština'];
const codes=['ru','en','uk','de','pl','es','fr','pt','cs'];
const lexicon={};
function vocabulary(keys,...translations){
 const ids=keys.split(' ');
 ids.forEach(id=>lexicon[id]=[]);
 translations.forEach((row,n)=>{
  const cells=row.split('|');
  if(cells.length!==ids.length)throw Error(ids[0]+' '+n+' '+cells.length);
  cells.forEach((value,i)=>lexicon[ids[i]].push(value))
 })
}
vocabulary('games collections apps settings choose back play fav recent library search sort filters clear random noresults empty emptyFav emptyRecent',
'Игры|Коллекции|Приложения|Настройки|Выбрать|Назад|Запуск|Избранное|Недавние|Все игры|Поиск|Сортировка|Фильтры|Сбросить|Случайная|Ничего не найдено|Нет игр|Нажми Y на игре, чтобы добавить её сюда|Здесь появятся выбранные для запуска игры',
'Games|Collections|Apps|Settings|Select|Back|Play|Favorites|Recent|All games|Search|Sort|Filters|Reset|Random|No matches|No games|Press Y on a game to add it here|Games you launch will appear here',
'Ігри|Колекції|Програми|Налаштування|Обрати|Назад|Запуск|Обране|Нещодавні|Усі ігри|Пошук|Сортування|Фільтри|Скинути|Випадкова|Нічого не знайдено|Немає ігор|Натисни Y на грі, щоб додати її сюди|Тут з’являться запущені ігри',
'Spiele|Sammlungen|Apps|Einstellungen|Wählen|Zurück|Starten|Favoriten|Zuletzt|Alle Spiele|Suche|Sortierung|Filter|Zurücksetzen|Zufall|Keine Treffer|Keine Spiele|Mit Y ein Spiel hinzufügen|Gestartete Spiele erscheinen hier',
'Gry|Kolekcje|Aplikacje|Ustawienia|Wybierz|Wstecz|Graj|Ulubione|Ostatnie|Wszystkie gry|Szukaj|Sortowanie|Filtry|Resetuj|Losowa|Brak wyników|Brak gier|Naciśnij Y na grze, aby ją dodać|Tutaj pojawią się uruchomione gry',
'Juegos|Colecciones|Aplicaciones|Ajustes|Elegir|Atrás|Jugar|Favoritos|Recientes|Todos los juegos|Buscar|Orden|Filtros|Restablecer|Al azar|Sin resultados|Sin juegos|Pulsa Y en un juego para añadirlo|Aquí verás los juegos iniciados',
'Jeux|Collections|Applis|Réglages|Choisir|Retour|Jouer|Favoris|Récents|Tous les jeux|Recherche|Tri|Filtres|Réinitialiser|Au hasard|Aucun résultat|Aucun jeu|Appuyez sur Y pour ajouter un jeu|Les jeux lancés apparaîtront ici',
'Jogos|Coleções|Aplicativos|Ajustes|Escolher|Voltar|Jogar|Favoritos|Recentes|Todos os jogos|Buscar|Ordenar|Filtros|Redefinir|Aleatório|Sem resultados|Sem jogos|Pressione Y no jogo para adicioná-lo|Os jogos iniciados aparecerão aqui',
'Hry|Kolekce|Aplikace|Nastavení|Vybrat|Zpět|Spustit|Oblíbené|Nedávné|Všechny hry|Hledat|Řazení|Filtry|Obnovit|Náhodná|Žádné výsledky|Žádné hry|Stisknutím Y přidáte hru|Zde se zobrazí spuštěné hry');
vocabulary('language color orange yellow layout covers list effects sound on off systems standard all history erase cancel confirm saved pc only done',
'Язык|Подсветка|Оранжевая|Жёлтая|Вид списка|Обложки|Список|Створки|Звук механизма|Вкл.|Выкл.|Платформы|Основные|Все|Очистить историю|Удалить список недавних игр?|Отмена|Очистить|Добавлено в недавние|Макет для ПК|Запуск доступен на приставке|Закрыть',
'Language|Accent|Orange|Yellow|Library view|Covers|List|Shutters|Shutter sound|On|Off|Platforms|Main|All|Clear history|Clear recently played games?|Cancel|Clear|Added to recent games|PC preview|Launch on the handheld|Close',
'Мова|Підсвічування|Помаранчеве|Жовте|Вигляд|Обкладинки|Список|Стулки|Звук механізму|Увімк.|Вимк.|Платформи|Основні|Усі|Очистити історію|Очистити список нещодавніх ігор?|Скасувати|Очистити|Додано до нещодавніх|Макет для ПК|Запуск доступний на консолі|Закрити',
'Sprache|Akzent|Orange|Gelb|Ansicht|Cover|Liste|Blenden|Mechanikton|An|Aus|Plattformen|Standard|Alle|Verlauf löschen|Zuletzt gespielte Titel löschen?|Abbrechen|Löschen|Zum Verlauf hinzugefügt|PC-Vorschau|Start auf der Konsole|Schließen',
'Język|Kolor|Pomarańczowy|Żółty|Widok|Okładki|Lista|Przesłony|Dźwięk przesłon|Wł.|Wył.|Platformy|Główne|Wszystkie|Wyczyść historię|Usunąć listę ostatnich gier?|Anuluj|Wyczyść|Dodano do ostatnich gier|Podgląd na PC|Uruchom na konsoli|Zamknij',
'Idioma|Color|Naranja|Amarillo|Vista|Portadas|Lista|Compuertas|Sonido mecánico|Sí|No|Plataformas|Principales|Todas|Borrar historial|¿Borrar la lista de juegos recientes?|Cancelar|Borrar|Añadido a recientes|Vista previa|Inicia el juego en la consola|Cerrar',
'Langue|Couleur|Orange|Jaune|Affichage|Jaquettes|Liste|Volets|Son mécanique|Oui|Non|Plateformes|Principales|Toutes|Effacer l’historique|Effacer la liste des jeux récents ?|Annuler|Effacer|Ajouté aux jeux récents|Aperçu PC|Lancement sur la console|Fermer',
'Idioma|Cor|Laranja|Amarelo|Visualização|Capas|Lista|Painéis|Som mecânico|Sim|Não|Plataformas|Principais|Todas|Limpar histórico|Limpar a lista de jogos recentes?|Cancelar|Limpar|Adicionado aos recentes|Prévia no PC|Inicie no console|Fechar',
'Jazyk|Barva|Oranžová|Žlutá|Zobrazení|Obaly|Seznam|Clony|Zvuk mechanismu|Zap.|Vyp.|Platformy|Hlavní|Všechny|Smazat historii|Smazat seznam nedávných her?|Zrušit|Smazat|Přidáno do nedávných|Náhled na PC|Spuštění na konzoli|Zavřít');
vocabulary('genre players year newer older any one multi single action platform puzzle sim strategy race sport fight music adventure shooter rpg arcade',
'Жанр|Игроки|Год|Сначала новые|Сначала старые|Любой|Один игрок|Для двоих и более|Только избранное|Экшен|Платформер|Головоломка|Симулятор|Стратегия|Гонки|Спорт|Файтинг|Ритм|Приключения|Шутер|RPG|Аркада',
'Genre|Players|Year|Newest first|Oldest first|Any|One player|Multiplayer|Favorites only|Action|Platformer|Puzzle|Simulation|Strategy|Racing|Sports|Fighting|Rhythm|Adventure|Shooter|RPG|Arcade',
'Жанр|Гравці|Рік|Спочатку нові|Спочатку старі|Будь-який|Один гравець|Кілька гравців|Лише обране|Екшен|Платформер|Головоломка|Симулятор|Стратегія|Перегони|Спорт|Файтинг|Ритм|Пригоди|Шутер|RPG|Аркада',
'Genre|Spieler|Jahr|Neueste zuerst|Älteste zuerst|Alle|Einzelspieler|Mehrspieler|Nur Favoriten|Action|Plattform|Rätsel|Simulation|Strategie|Rennen|Sport|Kampf|Rhythmus|Abenteuer|Shooter|RPG|Arcade',
'Gatunek|Gracze|Rok|Od najnowszych|Od najstarszych|Dowolny|Jeden gracz|Wieloosobowe|Tylko ulubione|Akcja|Platformowa|Logiczna|Symulacja|Strategia|Wyścigi|Sport|Bijatyka|Rytm|Przygoda|Strzelanka|RPG|Arcade',
'Género|Jugadores|Año|Más recientes|Más antiguos|Todos|Un jugador|Multijugador|Solo favoritos|Acción|Plataformas|Puzle|Simulación|Estrategia|Carreras|Deporte|Lucha|Ritmo|Aventura|Disparos|RPG|Arcade',
'Genre|Joueurs|Année|Plus récents|Plus anciens|Tous|Un joueur|Multijoueur|Favoris seuls|Action|Plateforme|Réflexion|Simulation|Stratégie|Course|Sport|Combat|Rythme|Aventure|Tir|RPG|Arcade',
'Gênero|Jogadores|Ano|Mais novos|Mais antigos|Todos|Um jogador|Multijogador|Só favoritos|Ação|Plataforma|Quebra-cabeça|Simulação|Estratégia|Corrida|Esporte|Luta|Ritmo|Aventura|Tiro|RPG|Arcade',
'Žánr|Hráči|Rok|Od nejnovějších|Od nejstarších|Vše|Jeden hráč|Více hráčů|Jen oblíbené|Akce|Plošinovka|Logická|Simulace|Strategie|Závody|Sport|Bojová|Rytmus|Dobrodružství|Střílečka|RPG|Arkádová');
function T(key){return lexicon[key]?.[prefs.lang]??key}

vocabulary('default',
'По умолчанию','Default','За замовчуванням','Standard','Domyślnie','Predeterminado','Par défaut','Padrão','Výchozí');
vocabulary('themes files input network media',
'Темы|Файлы|Управление|Сеть|Обложки',
'Themes|Files|Controls|Network|Artwork',
'Теми|Файли|Керування|Мережа|Обкладинки',
'Designs|Dateien|Steuerung|Netzwerk|Cover',
'Motywy|Pliki|Sterowanie|Sieć|Okładki',
'Temas|Archivos|Mandos|Red|Portadas',
'Thèmes|Fichiers|Contrôles|Réseau|Jaquettes',
'Temas|Arquivos|Controles|Rede|Capas',
'Motivy|Soubory|Ovládání|Síť|Obaly');


vocabulary('shell lineColor autoColor',
 'Тема|Обводка|Цвет темы','Theme|Outline|Theme color','Тема|Контур|Колір теми',
 'Design|Kontur|Designfarbe','Motyw|Kontur|Kolor motywu','Tema|Contorno|Color del tema',
 'Thème|Contour|Couleur du thème','Tema|Contorno|Cor do tema','Motiv|Obrys|Barva motivu');
vocabulary('system design led updateOS about scan known pair devices apply grid',
 'Система|Дизайн темы|Подсветка стиков|Обновление системы|Об устройстве|Поиск сетей|Сохранённые сети|Поиск устройств|Мои устройства|Применить|Выбор цвета',
 'System|Theme design|Stick lighting|System update|About device|Scan networks|Saved networks|Pair device|My devices|Apply|Select color',
 'Система|Дизайн теми|Підсвічування стіків|Оновлення системи|Про пристрій|Пошук мереж|Збережені мережі|Пошук пристроїв|Мої пристрої|Застосувати|Вибір кольору',
 'System|Design anpassen|Stick-Beleuchtung|Systemupdate|Über das Gerät|Netze suchen|Gespeicherte Netze|Gerät koppeln|Meine Geräte|Übernehmen|Farbauswahl',
 'System|Wygląd motywu|Podświetlenie drążków|Aktualizacja systemu|O urządzeniu|Szukaj sieci|Zapisane sieci|Sparuj urządzenie|Moje urządzenia|Zastosuj|Wybierz kolor',
 'Sistema|Diseño del tema|Luces de palancas|Actualizar sistema|Acerca del equipo|Buscar redes|Redes guardadas|Vincular dispositivo|Mis dispositivos|Aplicar|Elegir color',
 'Système|Style du thème|Éclairage des sticks|Mise à jour système|À propos|Rechercher un réseau|Réseaux enregistrés|Associer un appareil|Mes appareils|Appliquer|Choisir la couleur',
 'Sistema|Estilo do tema|Luzes dos analógicos|Atualizar sistema|Sobre o dispositivo|Procurar redes|Redes salvas|Parear dispositivo|Meus dispositivos|Aplicar|Escolher cor',
 'Systém|Vzhled motivu|Podsvícení páček|Aktualizace systému|O zařízení|Vyhledat sítě|Uložené sítě|Spárovat zařízení|Moje zařízení|Použít|Výběr barvy');
vocabulary('power sleep restart shutdown space folder open resume testPad hold',
 'Питание|Сон|Перезагрузка|Выключение|Пробел|Папка|Открыть|Вернуться|Проверка геймпада|Нажмите кнопку или отклоните стик',
 'Power|Sleep|Restart|Shut down|Space|Folder|Open|Resume|Controller test|Press a button or move a stick',
 'Живлення|Сон|Перезапуск|Вимкнення|Пробіл|Папка|Відкрити|Повернутися|Перевірка геймпада|Натисніть кнопку або рухайте стік',
 'Energie|Ruhemodus|Neustart|Ausschalten|Leerzeichen|Ordner|Öffnen|Fortsetzen|Controller-Test|Taste drücken oder Stick bewegen',
 'Zasilanie|Uśpij|Uruchom ponownie|Wyłącz|Spacja|Folder|Otwórz|Wznów|Test kontrolera|Naciśnij przycisk lub porusz drążkiem',
 'Energía|Suspender|Reiniciar|Apagar|Espacio|Carpeta|Abrir|Continuar|Probar mando|Pulsa un botón o mueve la palanca',
 'Alimentation|Veille|Redémarrer|Éteindre|Espace|Dossier|Ouvrir|Reprendre|Test manette|Appuyez sur une touche ou bougez le stick',
 'Energia|Suspender|Reiniciar|Desligar|Espaço|Pasta|Abrir|Continuar|Teste do controle|Pressione um botão ou mova a alavanca',
 'Napájení|Spánek|Restartovat|Vypnout|Mezera|Složka|Otevřít|Pokračovat|Test ovladače|Stiskněte tlačítko nebo pohněte páčkou');
vocabulary('stats launches leaderGame leaderSystem videos intros noStats uniqueGame',
 'Статистика|Запуски|Любимая игра|Любимая платформа|Видеопревью|Заставки|Запусти игру, чтобы увидеть статистику|Разных игр',
 'Statistics|Launches|Top game|Top platform|Video previews|Splash screens|Launch a game to see your stats|Unique games',
 'Статистика|Запуски|Улюблена гра|Улюблена платформа|Відеоогляди|Заставки|Запусти гру, щоб побачити статистику|Різних ігор',
 'Statistik|Starts|Lieblingsspiel|Lieblingsplattform|Videovorschau|Startbilder|Starte ein Spiel, um die Statistik zu sehen|Gespielte Titel',
 'Statystyki|Uruchomienia|Ulubiona gra|Ulubiona platforma|Podgląd wideo|Ekrany startowe|Uruchom grę, aby zobaczyć statystyki|Różne gry',
 'Estadísticas|Inicios|Juego favorito|Plataforma favorita|Vídeos|Pantallas de inicio|Inicia un juego para ver estadísticas|Juegos distintos',
 'Statistiques|Lancements|Jeu favori|Plateforme favorite|Aperçus vidéo|Écrans de démarrage|Lancez un jeu pour voir les statistiques|Jeux distincts',
 'Estatísticas|Inícios|Jogo favorito|Plataforma favorita|Prévia de vídeo|Telas de início|Inicie um jogo para ver as estatísticas|Jogos diferentes',
 'Statistiky|Spuštění|Oblíbená hra|Oblíbená platforma|Ukázky videí|Úvodní obrazovky|Spusťte hru pro zobrazení statistik|Různé hry');

const W=528,H=297,systems=['ARCADE','PS1','N64','PSP','DC','GBA','PORTS'];
const tabs=['Игры','Статистика','Приложения','Настройки'];
const mod=(n,size)=>((n%size)+size)%size, clamp=n=>Math.min(1,Math.max(0,n));
let g,ratio,bg,head,plates,logos,labels;
let pos=5,target=5,tab=0,inMenu=false;
let animation,raf=0;
const reduce=matchMedia('(prefers-reduced-motion: reduce)');
const white='#fbfbfd';
function surface(w,h,draw){
 const c=document.createElement('canvas');
 c.width=Math.ceil(w*ratio);c.height=Math.ceil(h*ratio);
 const old=g;g=c.getContext('2d');g.scale(c.width/w,c.height/h);
 g.lineCap='round';g.lineJoin='round';draw();g=old;
 return c;
}
function stops(grad,list){for(const [x,c] of list)grad.addColorStop(x,c);return grad}
function line(x,y,X,Y,list){return stops(g.createLinearGradient(x,y,X,Y),list)}
function vert(y,Y,list){return line(0,y,0,Y,list)}
function path(d,fill,stroke,width=1){
 const p=typeof d==='string'?new Path2D(d):d;
 if(fill){g.fillStyle=fill;g.fill(p)}
 if(stroke){g.strokeStyle=stroke;g.lineWidth=width;g.stroke(p)}
}
const edge=(d,c,w)=>path(d,null,c,w);
function box(x,y,w,h,c){g.fillStyle=c;g.fillRect(x,y,w,h)}
function round(x,y,w,h,r,c,s,l){let p=new Path2D();p.roundRect(x,y,w,h,r);path(p,c,s,l)}
function circle(x,y,r,c,s,l){let p=new Path2D();p.arc(x,y,r,0,Math.PI*2);path(p,c,s,l)}
function aura(x,y,w,h,c=tint(.65)){
 g.save();g.translate(x,y);g.scale(w,h);
 const grad=stops(g.createRadialGradient(0,0,0,0,0,1),[[0,c],[.33,tint(.35)],[1,tint(0)]]);
 box(-1,-1,2,2,grad);g.restore()
}
function shadow(blur,c,fn,dy=0){
 g.save();g.shadowBlur=blur*ratio;g.shadowColor=c;g.shadowOffsetY=dy*ratio;fn();g.restore()
}
function flare(x,y,w=37,h=6){
 aura(x,y,w,h);aura(x,y,w*.55,h*.91,hot());
 g.save();g.translate(x,y);g.scale(w/36,h/6);
 const lit=line(-34,0,34,0,[[0,tint(0)],[.32,hot()],[.46,'#fff9cf'],[.54,'#fff'],[.7,hot()],[1,tint(0)]]);
 path('M-34 0L-4 -1H5L34 0L5 1H-5Z',lit);g.restore()
}
function text(str,x,y,size,color=white,width=1,weight=500){
 g.save();g.translate(x,y);g.scale(width,1);
 g.font=(weight>=600?650:weight===450?620:540)+' '+size+'px Tektur,Arial,sans-serif';
 const limit=systems.includes(str)?(size>18?91:58):tabs.includes(str)?[69,74,78,66][tabs.indexOf(str)]:str===T('choose')?42:str===T('back')?32:str==='100%'?27:33;
 g.scale(Math.min(1,limit/Math.max(1,g.measureText(str).width*width)),1);
 g.textBaseline='middle';g.textAlign='center';g.fillStyle=color;g.fillText(str,0,0);g.restore();
}
function status(){realStatus()}
function logo(i){
 const c=white;
 switch(i){
 case 0:
  edge('M-12 -17H12V-9L9 -7V0L13 5V17H-13V5L-9 0V-7L-12 -9ZM-12 -9H12M-9 0H9M-13 5H13M-8 -15H8M-9 15V8H9V15',c,1.8);
  round(-6,-6,12,4,1,null,c,1);circle(7,2.4,.85,c);break;
 case 1:
  path('M-5 -18Q4 -16 10 -13Q16 -10 14 -1Q13 4 7 2V-9Q6 -12 3 -12V18L-5 15Z',c);
  path('M-7 3L-17 6Q-25 9 -18 12L-7 15V11L-13 10Q-16 9 -13 8L-7 6ZM5 7L11 5Q15 4 20 6Q26 8 21 10L5 16V13L16 9Q18 7 14 8L5 11Z',c);
  circle(21,15,1.35,null,c,.6);break;
 case 2:{
  const light='#ededed',mid='#bbbcbf',dark='#77777c';
  path('M-19 -9L-11 -14L-5 -11L0 -16L7 -13L12 -15L19 -11L0 -1Z',c);
  path('M-19 -9L-12 -6L-12 15L-19 11Z',mid);
  path('M-12 -6L-6 -9L-6 11L-12 15Z',dark);
  path('M-12 -6L-5 -2L-5 6L-12 -1Z',light);
  path('M0 -4L7 -8L7 15L0 19Z',mid);
  path('M0 -4L-7 -8L-7 15L0 19Z',light);
  path('M7 -8L13 -12L13 6L7 0Z',dark);
  path('M13 -7L19 -11V10L13 14Z',mid);
  path('M13 -7L7 -10L7 1L13 14Z',light);
  path('M-7 -8L0 -12L7 -8L0 -4Z',c);
  path('M-19 -9L-12 -13L-6 -10L-12 -6Z',c);
  path('M-6 -10L-5 -17L1 -20L7 -17L7 -12L0 -8Z',mid);
  path('M-5 -17L1 -20L7 -17L0 -14Z',c);
  path('M0 -14L7 -17V-12L0 -9Z',dark);break;
 }
 case 3:
  edge('M-24 -20H24L34 -17Q42 -11 42 0Q42 11 34 17L24 20H-24L-34 17Q-42 11 -42 0Q-42 -11 -34 -17Z',c,2.1);
  round(-22.2,-14.5,44.4,29,1.2,null,c,2.2);
  edge('M-35 -14H-28M28 -14H35',c,1.1);
  for(let k=0;k<4;k++){
   let x=Math.cos(k*Math.PI/2)*4.6,y=Math.sin(k*Math.PI/2)*4.6-1;
   circle(32+x,y,1.7,c);round(-32+x-1.6,y-1.6,3.2,3.2,.65,c)
  }
  circle(-32,8,2.2,null,c,1.1);break;
 case 4:{
  // Single open coil. Build once on the same sprite surface as the other marks.
  let line='';
  for(let n=0;n<=160;n++){
   const t=n/160,r=20-18.7*t,angle=.7-5.3*Math.PI*t;
   line+=(n?'L':'M')+(r*Math.cos(angle)+.85).toFixed(2)+' '+(r*Math.sin(angle)+.45).toFixed(2)
  }
  g.save();g.lineCap='round';g.lineJoin='round';edge(line,c,3.55);g.restore();break
 }
 case 5:{
  const ink='#090a0d';
  path('M-29 -11L-18 -14Q0 -17 18 -14L29 -11Q33 -1 28 9L17 14H-17L-28 9Q-33 -1 -29 -11Z',c);
  round(-15.5,-12,31,23.5,2.4,ink);round(-12,-9,24,16,1.3,null,c,1.4);
  edge('M-27 0H-18M-22.5 -4.5V4.5',ink,2.6);
  circle(20,1,2.2,ink);circle(26,-2,2.2,ink);
  circle(-22,8,1,ink);circle(-18.5,8,1,ink);
  for(let n=0;n<3;n++)edge('M'+(20+2*n)+' 6l1 3',ink,.85);
  break
 }
 case 6:
  ['00100000100','00010001000','00111111100','01111111110','11101110111','11111111111','10111111101','10100000101','00011011000'].forEach((row,y)=>[...row].forEach((bit,x)=>{if(bit==='1')box((x-5.5)*3.9,(y-4.5)*3.9,4,4,c)}));break;
 }
}
function pspWord(){
 g.save();g.transform(1,0,-.32,1,2.4,0);
 edge('M-28 7V0H-13Q-10 0 -10 -3.4Q-10 -7 -13 -7H-28M8 -7H-4Q-7 -7 -7 -3.5Q-7 0 -4 0H4Q7 0 7 3.5Q7 7 4 7H-8M11 7V0H25Q28 0 28 -3.5Q28 -7 25 -7H11',white,2.55);
 g.restore()
}
function tabIcon(i,c){
 const pen=(d,w=1.65)=>edge(d,c,w);
 if(i===0){
  pen('M-10 10Q-16 12 -13 0L-11 -7Q-10 -10 -6 -10L-3 -9H3L6 -10Q10 -10 11 -7L13 0Q16 12 10 10L5 5H-5Z');
  pen('M-10 -2H-4M-7 -5V1',1.8);
  for(const [x,y] of [[5,-2],[10,-2],[7.5,-4.5],[7.5,.5]])circle(x,y,1,c)
 }else if(i===1){
  pen('M-10 -9H-3L0 -6H10V8H-10ZM-10 -3H10');
 }else if(i===2){
  for(const x of [-9,1.6])for(const y of [-9,1.6])round(x,y,7.4,7.4,1.25,null,c,1.55)
 }else if(i===4){
  pen('M-10 9V0H-6V9ZM-2 9V-9H2V9ZM6 9V-5H10V9Z',1.45)
 }else{
  let d='';
  for(let t=0;t<8;t++)for(const [a,r] of [[-.40,8.35],[-.23,8.35],[-.17,11.1],[.17,11.1],[.23,8.35]]){
    const phi=t*Math.PI/4+a;d+=(d?'L':'M')+r*Math.cos(phi)+' '+r*Math.sin(phi)
  }
  pen(d+'Z',1.45);circle(0,0,3.8,null,c,1.55)
 }
}
const platePath='M-30 -79H66L72 -73L44 69L33 79H-65L-72 72L-43 -68Z';
function plate(lit){
 g.translate(96,102);
 const d=platePath;
 shadow(9,'#000',()=>path(d,'#020202','#030303',3),4);
 if(lit){
  shadow(18,tint(1),()=>edge(d,tint(.96),6));
  shadow(8,hot(),()=>edge(d,tint(.95),4.6))
 }
 const base=line(-13,-79,19,80,[[0,blend(skin[2],skin[1],.22)],[.11,skin[2]],[.35,skin[3]],[.65,blend(skin[3],'#000000',.67)],[.87,skin[3]],[1,skin[2]]]);
 path(d,base);
 g.save();g.clip(new Path2D(d));
 box(-74,-79,148,158,line(-69,-20,60,14,[[0,'#00000000'],[.38,'#00000000'],[.78,'#000000b5'],[1,'#09090a66']]));
 path('M-53 -79H31L-70 55Z',line(-40,-80,1,-37,[[0,'#ffffff0d'],[1,'#ffffff00']]));
 aura(-13,82,72,lit?21:15,hot());
 if(lit){
  aura(11,-81,62,15,hot());
  shadow(12,tint(),()=>edge(d,tint(.95),5));
  shadow(7,tint(),()=>edge(d,tint(.8),3))
 }
 g.restore();
 if(lit){
  edge(d,tint(),4.4);edge(d,hot(),2.9);
  edge(d,blend(hot(),'#ffffff',.52),1.28);
  flare(4,-79,37,5.5);flare(-19,79,43,5.2)
 }else{
  edge(d,line(-12,-79,9,79,[[0,'#c7c7c8'],[.15,'#77777a'],[.52,'#323235'],[.78,'#232326'],[.963,skin[2]],[1,tint(.94)]]),1.2);
  edge('M-42 -68L-30 -79H26','#c6c6c7',.74);
  flare(-10,78.8,58,7)
 }
}
let homeSkin,homeColors,homeLang,homeSystems,headSkin,headColors;
function cache(){
 if(!head||headSkin!==skin||headColors!==colors){
  head=surface(W,railHeight+6,topPanel);headSkin=skin;headColors=colors
 }
 if(!logos)logos=baseIDs.map((_,i)=>surface(94,50,()=>{g.translate(47,25);logo(i)}));
 if(!bg)prepareHome()
}
function prepareHome(){
 const key=ids.join(',');
 if(bg&&homeSkin===skin&&homeColors===colors&&homeLang===prefs.lang&&homeSystems===key)return;
 homeLang=prefs.lang;homeSystems=key;cachedRail=null;
 if(homeSkin!==skin||homeColors!==colors){
 homeSkin=skin;homeColors=colors;
 bg=surface(W,H,chassis);topLeaf=bottomLeaf=null;
 plates=[0,1].map(on=>surface(192,204,()=>plate(on)));
 }
 labels=[];
 labelFor=(i)=>{const str=systems[i];return labels[i]??=[0,1].map(active=>surface(130,38,()=>{
  g.translate(65,19);
  if(ids[i]==='psp'&&active)pspWord();
  else{
   if(active)g.transform(1,0,-.22,1,0,0);
   text(str,0,1,active?21:17,white,active?1.06:.93,active?600:450)
  }
 }))};
}

function mix(table,d){
 const k=Math.min(Math.floor(d),table.length-2);return table[k]+(table[k+1]-table[k])*(d-k)
}
function sprite(c,x,y,w,h,alpha=1){
 if(alpha<=0)return;
 g.globalAlpha=clamp(alpha);g.drawImage(c,x-w/2,y-h/2,w,h);g.globalAlpha=1
}
function drawCard(j){
 const delta=j-pos,d=Math.abs(delta),sign=Math.sign(delta),i=mod(j,systems.length);
 const cx=264+sign*mix([0,82,158,222,289],d);
 const ux=264+sign*mix([0,96,169,233,299],d);
 const scale=mix([1,.833,.722,.592,.51],d);
 const light=clamp(1-d),alpha=clamp(4-d);
 const iw=ids[i]==='psp'?mix([1,.65,.566,.486,.46],d):mix([1,.87,.76,.62,.56],d);
 const w=192*mix([1,.893,.786,.69,.65],d),h=204*scale;
 const iconY=mix([120,119,122,124,124],d),ty=mix([174,159,156,152,152],d);
 sprite(plates[0],cx,131,w,h,alpha);
 sprite(plates[1],cx,131,w,h,light);
 // Collections have no text baseline. Center their glyphs in the exposed part of each plate.
 if(groups.includes(ids[i])){
  const middle=264+sign*mix([0,95,168,233.5,299],d);
  const size=mix([59,43,37,31,26],d);
  cardEmblem(i,middle,131,size,size,alpha);
  return
 }
 const k=baseIDs.indexOf(ids[i]);
 if(k>=0)sprite(logos[k],ux,iconY,94*iw,50*iw,alpha);
 else cardEmblem(i,ux,iconY,(46+37*light)*iw,(38+5*light)*iw,alpha);
 const label=labelFor(i);
 const f=mix([1,1,.906,.78,.7],d)*(k===0?.85:k===6?.92:1);
 const lx=ux-mix([0,5,4,3,2],d);
 sprite(label[0],lx,ty,130*f,38*f,alpha*(1-light));
 sprite(label[1],lx-8*light,ty,130*f,38*f,light)
}
function paintHome(){
 g=screenContext;
 g.setTransform(screenCanvas.width/W,0,0,screenCanvas.height/H,0,0);
 g.drawImage(bg,0,0,W,H);
 const order=[];
 for(let j=Math.floor(pos)-3;j<=Math.floor(pos)+4;j++)if(Math.abs(j-pos)<4)order.push(j);
 order.sort((a,b)=>Math.abs(b-pos)-Math.abs(a-pos));
 g.save();g.translate(0,H/2-131);
 for(const j of order)drawCard(j);
 g.restore();homeRail()
}
function requestFrame(){if(!raf)raf=requestAnimationFrame(tick)}
function tick(time){
 raf=0;
 if(animation){
  const u=clamp((time-animation.start)/animation.ms);
  pos=animation.from+(target-animation.from)*(1-(1-u)**3);
  if(u>=1){animation=null;pos=target=mod(target,systems.length)}
 }
 updateDoor(time);render();if(animation||door)requestFrame()
}
function slide(steps){
 inMenu=false;
 target+=steps;tab=0;
 if(reduce.matches){animation=null;pos=target=mod(target,systems.length)}
 else animation={from:pos,start:performance.now(),ms:Math.min(385,208+55*Math.abs(target-pos))};
 requestFrame();inform()
}
function selectTab(i){
 inMenu=true;
 tab=i;
 requestFrame();inform()
}
function move(step){if(inMenu)selectTab(1+mod(tab-1+step,tabs.length-1));else slide(step)}

const stateKey='rg52-pc-v2', q=document.querySelector('#q');
let prefs={plays:{},videos:!reduce.matches,intros:true,lang:0,theme:0,accent:-1,covers:true,shutters:true,sound:true,all:true,fav:[],recent:[],cursor:{}};
try{Object.assign(prefs,JSON.parse(localStorage.getItem(stateKey)||'{}'))}catch{}
if(!Number.isInteger(prefs.lang)||prefs.lang<0||prefs.lang>8)prefs.lang=0;
if(!Number.isInteger(prefs.theme)||prefs.theme<0||prefs.theme>39)prefs.theme=0;
if(!Number.isInteger(prefs.accent)||prefs.accent< -1||prefs.accent>39)prefs.accent=-1;
for(const k of ['plays','playMS','cursor'])if(!prefs[k]||typeof prefs[k]!=='object'||Array.isArray(prefs[k]))prefs[k]={};
function normalizeDurations(){
 for(const id of Object.keys(prefs.playMS)){
  const ms=prefs.playMS[id];
  if(!Number.isSafeInteger(ms)||ms<0)delete prefs.playMS[id]
 }
}
normalizeDurations();
if('yellow' in prefs){prefs.theme=prefs.yellow?1:0;delete prefs.yellow}
const save=()=>{try{localStorage.setItem(stateKey,JSON.stringify(prefs))}catch{}};
const baseIDs=['arcade','psx','n64','psp','dreamcast','gba','ports'], baseNames=systems.slice();
const extra=Object.keys(platforms).filter(k=>!baseIDs.includes(k)).sort((a,b)=>a.localeCompare(b));
const tools=['PortMaster','ThemeMaster','File Manager','351Files','Controller Tester'];
const groups=['fav','recent','library'];
const menusByPage={
 apps:tools,
 led:['ledPower','ledEffect','ledHue','ledTheme'],
 audioMenu:['noiseGate','gateMode','wakeKeys','quietOutput','sound'],
 panelMenu:['backlightLCD','brightnessLCD','contrastLCD','saturationLCD','hueLCD','resetLCD'],
 settings:['audioMenu','panelMenu','idleMenu','Wi-Fi','Bluetooth','design','system','power'],
 system:['smartCPU','language','systems','refreshGames','history','clockHUD','batteryHUD','quickTitle','emuTitle','ScreenScraper','holdPower','confirmOff','Options','updateOS','about','interfaceTheme','stockMenu'],
 design:['shell','lineColor','led','layout','effects','videos','intros'],
 'Wi-Fi':['scan','known'],
 Bluetooth:['pair','devices'],
 idleMenu:['dimMinutes','sleepMinutes'],
 power:['shutdown','restart','sleep']
};
menusByPage.quickTitle=['panelMenu','audioMenu','led','clockHUD','batteryHUD','cpuTemp','cpuFreq','ramHUD'];
const positions=Object.fromEntries(Object.keys(menusByPage).map(k=>[k,0]));
const adjustable=[...menusByPage.idleMenu,...menusByPage.led,...menusByPage.panelMenu.slice(0,5),'language','systems','layout','effects','videos','intros','clockHUD','batteryHUD','holdPower','confirmOff','smartCPU',...menusByPage.audioMenu];
const paletteKind=key=>({shell:'theme',lineColor:'accent'})[key];
let ids,labelFor,page='home',door=null,modal=null,section='',index=0,offset=0,view=[],pool=[],layout=false;
let filter,genres,focusRow=0,buttons=[],pointer,audio,frameTime,loading=true;
const timeNow=()=>new Date().toTimeString().slice(0,5);
const fresh=()=>({q:'',sort:0,genre:0,players:0,fav:false});
const filtered=()=>filter.q||filter.genre||filter.players||filter.fav;
const fav=x=>prefs.fav.includes(x.id);
const cursor=()=>positions[page];
const menuKey=()=>menusByPage[page][cursor()];
function options(){
 configurePalette();
 tabs.splice(0,tabs.length,...['games','stats','apps','settings'].map(T));
 document.documentElement.lang=codes[prefs.lang];q.setAttribute('aria-label',T('search'));
 screenCanvas.setAttribute('aria-label',tabs.join(', ')+'. ← → ↑ ↓ · Enter / Esc · Y '+T('fav')+' · / '+T('search'));
 ids=liveSystems();
 systems.splice(0,systems.length,...ids.map(id=>groups.includes(id)?T(id):baseNames[baseIDs.indexOf(id)]||id.toUpperCase()));
 if(!animation&&(target<0||target>=ids.length))pos=target=0;
 if(ratio)cache()
}
function inform(){
 const value=modal?.type==='search'?T('search')+' '+keyLabel(selectedKey()):modal?.type==='powerConfirm'||modal?.type==='clear'?modal.title+' '+T(modal.choice?(modal.type==='clear'?confirmCaption(modal):modal.action):'cancel'):modal?.title??(palette?T(menuKey())+' '+(palette.kind==='theme'?skin[0]:accentName()):page==='home'?(inMenu?tabs[tab]:systems[mod(target,systems.length)]):
 page==='stats'?statsDescription():page==='games'?(view[index]?.title||T('noresults')):currentRows()[cursor()].join(' '));
 output.textContent=value;screenCanvas.setAttribute('aria-description',value)
}
function update(){inform();requestFrame()}
const images=new Map();
function imageFor(src){
 if(!images.has(src)){
  const img=new Image();images.set(src,img);img.onload=()=>requestFrame();img.onerror=()=>requestFrame();img.src=src;
  if(images.size>22)images.delete(images.keys().next().value)
 }
 const img=images.get(src);
 images.delete(src);images.set(src,img);
 return img
}
function fit(img,x,y,w,h,alpha=1){
 if(!img.naturalWidth||!img.complete)return;
 const s=Math.min(w/img.naturalWidth,h/img.naturalHeight);
 sprite(img,x,y,s*img.naturalWidth,s*img.naturalHeight,alpha)
}
function emblem(i,x,y,w,h,a=1,id=ids[i]){
 if(groups.includes(id)){
  g.save();g.globalAlpha=a;g.translate(x,y);const s=h/42;g.scale(s,s);g.lineCap='round';g.lineJoin='round';
  if(id==='fav'){
   let starPath='';
   for(let j=0;j<10;j++){const r=j%2?10:21,angle=j*Math.PI/5-Math.PI/2;
    starPath+=(j?'L':'M')+r*Math.cos(angle)+' '+(2+r*Math.sin(angle))}
   edge(starPath+'Z',white,2.7)
  }else if(id==='library'){
   edge('M-19 -16H-12V16H-19ZM-7 -16H0V16H-7ZM5 -14L12 -16L20 14L13 16ZM-18 9H-13M-6 9H-1M12 9L18 7',white,2.4)
  }else{
   edge('M-16 -8A18 18 0 1 1-17 7M-18 -16v10h10M0 -10V0l8 5',white,2.8)
  }
  g.restore();return
 }
 const k=baseIDs.indexOf(id);
 if(k>=0){sprite(logos[k],x,y,w,h,a);return}
 if(localMarks.includes(id))return localMark(id,x,y,w,h,a);
 const img=imageFor('/roms/themes/es-theme-nes-box/'+id+'/system.png');
 if(img.complete&&img.naturalWidth)fit(img,x,y,w,h,a);
 else localMark(id,x,y,w,h,a)
}
// Build once. The header, history and carousel never scan all titles on a frame.
const gamesByID=new Map(),bySystem=new Map();
let folders=[],trail=[];
function indexCatalog(){
 gamesByID.clear();bySystem.clear();
 for(const game of catalog){
  gamesByID.set(game.id,game);
  if(!bySystem.has(game.sys))bySystem.set(game.sys,[]);
  bySystem.get(game.sys).push(game)
 }
}
indexCatalog();
function getPool(key){
 if(key==='library')return catalog;
 if(key==='fav'||key==='recent')return prefs[key].map(id=>gamesByID.get(id)).filter(Boolean);
 return bySystem.get(key)||[]
}
function cursorKey(){return [section,...folders].join('/')}
function folderView(games,prefix){
 const dirs=new Map(),leaves=[];
 for(const item of games){
  const next=item.directory?.slice(prefix.length).split('/')[0];
  if(!next){leaves.push(item);continue}
  if(!dirs.has(next))dirs.set(next,{id:'dir:'+prefix+next,title:next,isFolder:true,count:0});
  dirs.get(next).count++
 }
 return [...dirs.values()].sort((a,b)=>a.title.localeCompare(b.title)).concat(leaves)
}
function setView(keep){
 const prefix=folders.length?folders.join('/')+'/':'';
 const source=getPool(section);
 pool=prefix?source.filter(x=>x.directory===prefix.slice(0,-1)||x.directory?.startsWith(prefix)):source;
 const query=filter.q.toLowerCase(),favorites=filter.fav?new Set(prefs.fav):null;
 view=pool.filter(x=>(!favorites||favorites.has(x.id))&&(!filter.genre||x.genre===genres[filter.genre])&&
 (!filter.players||(filter.players===1?x.players===1:x.players>1))&&(!query||x.title.toLowerCase().includes(query)));
 if(filter.sort===1||filter.sort===2)view.sort((a,b)=>(filter.sort===1?1:-1)*a.title.localeCompare(b.title));
 if(filter.sort>2)view.sort((a,b)=>{
  // ES uses a dash for missing dates. Keep undated games last in either direction.
  const x=Number(a.year)||0,y=Number(b.year)||0;
  if(!x||!y)return Number(!x)-Number(!y);
  return filter.sort===3?y-x:x-y
 });
 // A search or a filter must also find titles deeper in this branch.
 if(!groups.includes(section)&&!filtered())view=folderView(view,prefix);
 index=Math.max(0,keep?view.findIndex(x=>x.id===keep):0);
 layout=prefs.covers&&pool.some(x=>x.art||prefs.videos&&videoSource(x));
 offset=Math.max(0,Math.min(index-3,view.length-8))
}
function listFor(key){
 section=key;folders=[];trail=[];filter=fresh();genres=['any',...new Set(getPool(key).map(x=>x.genre).filter(Boolean))];
 if(key==='library'||key==='fav')filter.sort=1;
 setView(key==='recent'?null:prefs.cursor[key]);page='games';modal=null
}
function enterFolder(item){
 trail.push({id:item.id,offset,filter});
 prefs.cursor[cursorKey()]=item.id;folders.push(item.title);
 filter={...fresh(),sort:filter.sort};setView(prefs.cursor[cursorKey()]);update()
}
function leaveFolder(){
 const parent=trail.pop();folders.pop();filter=parent.filter;setView(parent.id);
 if(index>=parent.offset&&index<parent.offset+8)offset=parent.offset;
 update()
}
function at(n){
 if(!view.length)return;
 index=mod(n,view.length);prefs.cursor[cursorKey()]=view[index].id;
 if(index<offset)offset=index;
 if(index>offset+7)offset=index-7;
 update()
}
function mark(){
 const item=view[index];if(!item||item.isFolder)return;
 if(_host('favorite',item.ref,!fav(item))===false){info(T('fav'),T('unavailableLCD'));return}
 prefs.fav=fav(item)?prefs.fav.filter(id=>id!==item.id):prefs.fav.concat(item.id);
 prefs.removed=prefs.removed.filter(id=>id!==item.id);if(!fav(item))prefs.removed.push(item.id);
 const old=index;setView(item.id);at(Math.min(view.length-1,old));save();update()
}
function currentRows(){
 if(page==='idleMenu')return idleRows();
 if(page==='quickTitle')return quickParts.map(k=>[T(k),quickVisible(k)]);
 if(page==='device')return menusByPage.device;
 if(page==='apps')return tools.map((t,i)=>[appGames[i]?.utility?T(appGames[i].utility):appGames[i]?t:T('testPad'),appGames[i]?.sys||T('input')]);
 if(page==='audioMenu')return audioRows();
 if(page==='led')return ledRows();
 if(page==='panelMenu')return menusByPage[page].map((k,i)=>[T(k),i===5?'':panelData[i]<0?T('unavailableLCD'):panelData[i]+'%']);
 if(inOS())return menusByPage[page].map(k=>[osName(k),'']);
 const values={
  audioMenu:'',quickTitle:'L3 + R3',
  smartCPU:smartUnavailable?T('unavailableLCD'):T(prefs.smartCPU===false?'off':'on'),confirmOff:T(prefs.confirmOff===false?'answerNo':'answerYes'),holdPower:T(prefs.directOff?'directOff':'powerOptions'),clockHUD:indicatorValue('clockHUD'),batteryHUD:indicatorValue('batteryHUD'),
  system:'dArkOS',design:skin[0],'Wi-Fi':'',led:'RGB',ScreenScraper:T('media'),
  language:languages[prefs.lang],systems:systemsLabel(),
  history:String(prefs.recent.length),about:'RG52 Mini',
  shell:skin[0],lineColor:accentName(),layout:T(prefs.covers?'covers':'list'),
  effects:T(prefs.shutters?'on':'off'),sound:T(prefs.sound?'on':'off'),videos:T(prefs.videos?'on':'off'),intros:T(prefs.intros?'on':'off')
 };
 return menusByPage[page].map(k=>[T(k),values[k]??''])
}
function orderValues(){return [section==='recent'?T('recent'):T('default'),'A – Z','Z – A',T('newer'),T('older')]}
function filterRows(){return [[T('search'),filter.q||'…'],[T('sort'),orderValues()[filter.sort]],[T('genre'),T(genres[filter.genre])],
 [T('players'),T(['all','one','multi'][filter.players])],[T('single'),T(filter.fav?'on':'off')],[T('clear'),'↺']]}
function sound(close){if(prefs.sound)_host('sound',+close)}
function slideDoor(apply){
 if(!prefs.shutters||reduce.matches){apply();update();return}
 door={start:performance.now(),apply,shut:false,t:0};sound(false);requestFrame()
}
function updateDoor(time){
 if(!door)return;
 const ms=Math.max(0,time-door.start);

 if(ms>=196&&!door.shut){door.shut=true;door.apply();sound(true);inform()}
 const v=clamp(Math.min(ms/196,(480-ms)/216));
 door.t=v*v*(3-2*v);
 if(ms>=480)door=null
}

// Shell, midtone, deep shade and the recommended accent index.
const skins=[
 ['Ivory',    '#ebe3d5','#625c54','#1e1b19',0],
 ['Carbon',   '#393a3e','#1c1d20','#060608',3],
 ['Ranger',   '#416850','#1e382e','#08150f',3],
 ['Titanium', '#8995a5','#39424f','#111820',11],
 ['Abyss',    '#235593','#112e56','#030d20',9],
 ['Mars',     '#984136','#451b19','#1e0808',1],
 ['Amethyst', '#644380','#342045','#110b1f',14],
 ['Dune',     '#b99b6d','#594631','#21170d',2],
 ['Petrol',   '#1e736f','#124040','#031619',7],
 ['Burgundy', '#7d2947','#42192f','#1e0815',17]
];
const accents=[
 ['#ff6400','#ffa224'],['#ff2424','#ff6a62'],['#ffae00','#ffd363'],['#ffe100','#fff72b'],
 ['#98ef00','#bbff42'],['#1cd752','#62ff77'],['#00e695','#51ffc4'],['#00d6c3','#46ffeb'],
 ['#00cfe9','#61f5ff'],['#009dff','#42caff'],['#2566ff','#729dff'],['#8dbfff','#cce8ff'],
 ['#6243ff','#a091ff'],['#962cff','#c786ff'],['#dc29ff','#f286ff'],['#ff138f','#ff6dc3'],
 ['#ff3464','#ff7796'],['#ff846d','#ffb8a8'],['#efcc97','#ffe9bd'],['#c4d2ec','#ffffff']
];
// Preserve the original index of every saved colour.
accents.push(
 ['#d54113','#ff7944'],['#ed772d','#ffac76'],['#c79015','#efc444'],['#fcbd3c','#fff0a0'],
 ['#b2b610','#e3eb61'],['#63982f','#b4db69'],['#439d50','#84d58a'],['#259568','#76dbaa'],
 ['#03978a','#66dcc2'],['#2a8eac','#95dce5'],['#1471ba','#64b9ee'],['#4655b5','#9faaff'],
 ['#8866b5','#c6a9e3'],['#9b349b','#eb94e9'],['#bd3377','#f088ba'],['#bc3744','#f77887'],
 ['#ae6359','#eca297'],['#bf9678','#e8c2a8'],['#93a6b0','#c5d0d5'],['#a8bcb4','#d4e5d7']
);
skins.push(
 ['Obsidian','#303032','#121214','#020203',19],
 ['Arctic','#d9f6fc','#3a5761','#0d1920',8],
 ['Cobalt','#3158b1','#192c5d','#080c24',11],
 ['Olive','#8e9961','#393e28','#131609',24],
 ['Ember','#a04a28','#4b2115','#180a06',20],
 ['Violet','#773bc0','#311949','#100720',14],
 ['Forest','#146243','#0e3525','#041710',5],
 ['Bronze','#ab7656','#452d20','#130c09',37],
 ['Cherry','#a0193b','#430b1a','#17040b',16],
 ['Lagoon','#108e98','#0c373e','#021519',7],
 ['Steel','#748695','#2d363e','#0f151c',38],
 ['Iceberg','#8aaafd','#253765','#080d1e',29],
 ['Bamboo','#5ba54a','#1a421e','#081a0d',26],
 ['Magma','#802322','#320e11','#110404',1],
 ['Orchid','#bf58a2','#4a1f46','#1f0a1a',33],
 ['Sandstorm','#c2ad73','#4c4020','#211807',23],
 ['Neptune','#1c779d','#11334e','#071526',30],
 ['Clay','#b6796c','#512e2c','#241311',36],
 ['Sage','#8da492','#344c40','#101b16',39],
 ['Toxic','#849b25','#313d12','#101702',4],
 ['Solar','#ce8b29','#482f0f','#1b0e02',2],
 ['Frost','#adc4d2','#384956','#141922',11],
 ['Plasma','#4d3db8','#221b4f','#0a0720',15],
 ['Marine','#106062','#073332','#01100f',28],
 ['Rosewood','#944555','#432230','#1b090d',35],
 ['Ultramarine','#29449e','#0f2052','#040c27',10],
 ['Khaki','#ada57e','#45422e','#1a180d',25],
 ['Graphite','#494550','#201f27','#07080b',31],
 ['Aurora','#384a79','#191e3f','#0a0a22',6],
 ['Eclipse','#4b333f','#23171f','#09070b',21]
);

const railHeight=35,railBottom=H-railHeight;
let skin,ink,colors;
const tint=(a=1)=>'rgba('+ink+','+a+')';
const hot=()=>colors[1];
const rgb=c=>[1,3,5].map(i=>parseInt(c.slice(i,i+2),16));
function blend(a,b,t){
 const v=rgb(b);
 return 'rgb('+rgb(a).map((x,i)=>Math.round(x+(v[i]-x)*t))+')'
}
// The draft affects the preview only. Even pagehide saves the last confirmed choice.
let palette=null;
const selectedColor=kind=>palette?.kind===kind?palette.pick:prefs[kind];
function configurePalette(){
 skin=skins[selectedColor('theme')];
 const accent=selectedColor('accent');
 colors=accents[accent<0?skin[4]:accent];
 ink=rgb(colors[0]).join(',');
 q.style.caretColor=hot()
}
function styleChange(kind,step,exact){
 if(kind==='theme')prefs.theme=exact??mod(prefs.theme+step,skins.length);
 else prefs.accent=exact??(mod(prefs.accent+1+step,accents.length+1)-1);
 configurePalette();cache();save();update()
}
function accentName(){
 const accent=selectedColor('accent');
 return accent<0?T('autoColor'):String(accent+1).padStart(2,'0')+' / '+accents.length
}
function previewColor(kind,pick=prefs[kind]){
 const column=pick<0?(palette?.column??skin[4]%5):pick%5;
 palette={kind,pick,column};
 configurePalette();cache();update()
}
function gridMove(x,y){
 const {kind,pick,column}=palette;
 const count=kind==='theme'?skins.length:accents.length;
 if(pick===-1){
  if(y)previewColor(kind,column+(y<0?count-5:0));
  return
 }
 const next=y?pick+5*y:pick-column+mod(column+x,5);
 previewColor(kind,kind==='accent'&&(next<0||next>=count)?-1:mod(next,count))
}
function finishPalette(apply){
 if(apply){prefs[palette.kind]=palette.pick;save()}
 palette=null;configurePalette();cache();if(apply&&prefs.lamps.follow)applyLights();update()
}
function appearancePreview(kind){
 const theme=kind==='theme', pick=selectedColor(kind);
 const first=pick<0?0:Math.floor(pick/20)*20;
 center(theme?skin[0]:T('lineColor'),79,91,13.8,white,116,640);
 center((first?2:1)+' / 2',171,91,11,hot(),45,620);
 for(let j=0;j<20;j++){
  const i=first+j,x=22+j%5*34.5,y=110+Math.floor(j/5)*25;
  const c=theme?skins[i]:accents[i],h=19;
  const swatch=theme?line(x,y,x+24,y+18,[[0,c[1]],[.44,c[1]],[.45,c[2]],[1,c[3]]]):line(x,y,x+27,y+h,[[0,c[1]],[1,c[0]]]);
  if(pick===i)polygon(x-2,y-2,33,h+4,'#0c0c0f',palette?white:muted,palette?1.55:.85,5);
  polygon(x,y,29,h,swatch,'#121315',.7,4);
  if(theme)edge('M'+(x+4)+' '+(y+h-3)+'h20',accents[c[4]][1],1.6);
  hit(x-2,y-2,33,h+4,()=>previewColor(kind,i))
 }
 if(theme)center((pick+1)+' / '+skins.length,106,229,12,hot(),150,600);
 else{
  polygon(23,218,165,23,skin[3],pick<0?hot():steel,.85,4);
  circle(36,229.5,4,accents[skin[4]][1]);
  center(T('autoColor'),112,230,11,pick<0?hot():white,135,580);
  hit(23,218,165,23,()=>previewColor(kind,-1))
 }
}

function chassis(){
 box(0,0,W,H,vert(0,H,[[0,skin[2]],[.22,skin[3]],[.5,blend(skin[3],'#000000',.64)],[.85,skin[3]],[1,skin[2]]]));
 const glow=stops(g.createRadialGradient(265,149,10,265,149,270),[[0,skin[2]],[1,skin[3]+'00']]);
 box(0,0,W,H,glow)
}
function topPanel(){
 const shell=vert(0,34,[[0,skin[1]],[.055,blend(skin[1],'#ffffff',.12)],[.07,skin[2]],[.8,skin[3]],[1,skin[2]]]);
 box(0,0,W,35,shell);
 for(let sign of [1,-1]){
  g.save();g.translate(sign===1?0:W,0);g.scale(sign,1);
  path('M0 0H212L182 32H0Z',vert(0,32,[[0,skin[1]],[.06,skin[2]],[.11,blend(skin[2],skin[3],.38)],[1,skin[3]]]),'#07080a',.9);
  path('M142 0H201L181 21H163Z',line(154,0,180,22,[[0,skin[3]],[.62,skin[2]],[1,skin[1]]]),'#07080a',1.2);
  edge('M145 2L163 20H178L195 2',skin[1],.62);
  edge('M160 1L179 20','#ffffff19',.8);
  edge('M2 32H171L181 22',line(0,0,174,0,[[0,tint(0)],[.55,tint(.76)],[.92,hot()],[1,tint(.54)]]),1);
  flare(144,32,53,5);
  g.restore()
 }
 path('M179 0H349L318 33H210Z','#060709','#09090b',1.1);
 path('M183 0H345L316 30H212Z',vert(0,31,[[0,skin[2]],[.85,skin[3]],[1,skin[2]]]),skin[1],.82);
 path('M202 3H326L306 25H222Z',vert(2,27,[[0,'#0000006a'],[1,'#00000005']]));
 for(const sign of [-1,1]){
  g.save();g.translate(264,0);g.scale(sign,1);
  edge('M78 2L54 27H4',skin[1],.54);
  edge('M72 4L54 23','#080809',5);
  shadow(4,hot(),()=>edge('M63 14L55 22',hot(),3.4));
  edge('M62 15L56 21','#fffde8',1.3);
  g.restore()
 }
 g.save();g.translate(18,16);g.transform(1,0,-.23,1,1,0);
 path('M0 7L5 -7H8.5L3.5 7ZM6 7L11 -7H14.5L9.5 7Z',hot());
 write('dArk',17,0,19,white,56,'left',720);
 g.font='720 19px Tektur';
 write('OS',18+g.measureText('dArk').width,0,19,hot(),33,'left',720);g.restore();
 status();
 edge('M0 34.35H528','#040507',1.3);
 // A beveled front lip casts a shadow onto the recessed shutters.
 shadow(3.4,'#000000e0',()=>path('M179 22L192 34H336L349 22H346L336 31H192L182 22Z','#060709'),1.8);
 path('M198 24L208 36H320L330 24L318 33H210Z','#060709');
 edge('M200 25L209 35H319L328 25',skin[1],.72)
}
function romCount(){
 if(page==='home')return getPool(ids[mod(target,ids.length)]).length;
 if(page==='games')return pool.length;
 return catalog.length
}
const romLabel=count=>count+(count===1?' ROM':' ROMs');
function header(){
 g.drawImage(head,0,0,W,railHeight+6);
 const count=romCount();
 center(romLabel(count),W/2,14.7,13.3,white,85,635)
}
function baseRail(){
 box(0,railBottom,W,railHeight,vert(262,297,[[0,skin[1]],[.065,skin[2]],[.43,blend(skin[2],skin[3],.61)],[1,skin[3]]]));
 edge('M0 262H528',skin[1],.65);
 path('M0 262H115L110 265H0Z',hot());flare(70,263,60,5);
 edge('M395 295H502L526 271',tint(.56),.8)
}
function homeRail(){
 baseRail();
 for(let i=1;i<tabs.length;i++){
  const x=8+(i-1)*112, selected=inMenu&&tab===i;
  const c=selected?hot():white;
  if(selected)polygon(x,267,108,25,blend(skin[3],colors[0],.17),tint(.76),.8,4);
  navIcon(i===1?4:i,x+13,279.5,.69,c);
  center(tabs[i],x+64,280,11.3,c,79,selected?620:520);
  if(i<tabs.length-1)box(x+110,272,.6,15,'#ffffff3b');
  hit(x,262,108,35,()=>{selectTab(i);accept()})
 }
 if(inMenu)flare(62+(tab-1)*112,292,40,4);
 path('M342 297L375 262H386L353 297Z',skin[2],skin[1],.65);
 edge('M361 283L380 263H472',tint(.77),.84);flare(413,263,45,4.2);
 badge(385,279.5,'A');write(T('choose'),397,280,10.5,white,50);
 badge(459,279.5,'B');write(T('back'),471,280,10.5,white,37);
 hit(374,262,75,35,accept);hit(449,262,79,35,back)
}

const muted='#b4b6bd',steel='#45474d';
function write(s,x,y,size,color=white,max=500,align='left',weight=500){
 g.save();g.font=weight+' '+size+'px Tektur,Arial,sans-serif';g.textAlign=align;g.textBaseline='middle';g.fillStyle=color;
 g.fillText(String(s),x,y,max);g.restore()
}
const center=(s,x,y,sz,c,w,b)=>write(s,x,y,sz,c,w,'center',b);
const right=(s,x,y,sz,c,w,b)=>write(s,x,y,sz,c,w,'right',b);
const hit=(x,y,w,h,run)=>buttons.push({x,y,w,h,run});
function polygon(x,y,w,h,fill,stroke='#464649',sw=.6,cut=6){
 const c=cut;path('M'+x+' '+(y+c)+'l'+c+' -'+c+'h'+(w-c)+'v'+(h-c)+'l-'+c+' '+c+'h-'+(w-c)+'Z',fill,stroke,sw)
}
function highlight(x,y,w,h){
 polygon(x,y,w,h, line(x,0,x+w,0,[[0,blend(skin[3],colors[0],.37)],[.51,blend(skin[3],colors[0],.14)],[1,skin[3]]]),tint(.96),.85,5);
 path('M'+(x+2)+' '+(y+6)+'l4 -4v'+(h-4)+'h-4Z',hot());
 edge('M'+(x+9)+' '+(y+.3)+'h'+(w-10),line(x,0,x+w,0,[[0,hot()],[.55,tint(.18)],[1,hot()]]),.66);
 flare(x+w*.68,y+h,Math.min(31,w*.2),3.7)
}
function star(x,y,fill){
 let d='';for(let i=0;i<10;i++){let a=i*Math.PI/5-Math.PI/2,r=i%2?2.8:6.1;d+=(i?'L':'M')+(x+Math.cos(a)*r)+' '+(y+Math.sin(a)*r)}
 path(d+'Z',fill?hot():null,fill?hot():'#7d7e83',.85)
}
function navIcon(i,x,y,s,c){
 g.save();g.translate(x,y);g.scale(s,s);tabIcon(i,c);g.restore()
}
function badge(x,y,key,sz=8){
 const wide=key.length>1;
 if(wide)polygon(x-16,y-6,32,12,'#26262a','#bcbcc1',.7,2);
 else circle(x,y,sz,vert(y-sz,y+sz,[[0,'#fff'],[1,'#85858c']]),'#0a0a0a',.6);
 center(key,x,y+.25,wide?7.3:10.4,wide?white:'#101011',wide?28:12,720)
}
function footer(hints){
 baseRail();let x=11;
 for(const [key,caption,w,fn] of hints){
  const d=key.length>1?17:9;
  badge(x+d,279.5,key);write(caption,x+d*2+4,280,10.4,white,w-2*d-10);
  hit(x,262,w,35,fn);x+=w
 }
}
function memoScreen(slot,key,draw){
 if(g!==screenContext){draw();return}
 if(!_draw(19,slot,key)){draw();_draw(20,slot,key)}
}
function panelGradient(fill){
 if(g!==screenContext){box(0,0,W,H,fill);return}
 box(0,0,10,H,fill);_draw(21)
}
function frame(title,n,total){
 memoScreen(0,skin[0],()=>{
 panelGradient(vert(0,H,[[0,skin[2]],[.44,skin[3]],[1,blend(skin[3],'#000000',.35)]]));
 for(let i=0;i<14;i++)edge('M'+(345+i*12)+' 42l-118 218','#ffffff03',.7);
 });
 path('M12 49h4l-6 10H6ZM18 49h4l-6 10h-4Z',hot());
 write(title,27,54,13.8,white,347,'left',610);
 if(page!=='stats')right((total?String(n+1).padStart(2,'0'):'00')+' / '+String(total).padStart(2,'0'),514,54,11.3,hot(),74,610);
 edge('M10 65H505L516 54','#515158',.54);
 if(page==='games'&&filtered())right(T('filters'),428,54,10.2,hot(),52)
}
function gamesScreen(){
 const combined=groups.includes(section),item=view[index];
 const platform=labelForSystem(section);
 const pathName=folders.length?[platform,...folders].join('  /  '):platforms[section]&&platforms[section]!==platform?platform+'   /   '+platforms[section]:platform;
 frame(combined?T(section):pathName,index,view.length);
 if(!item){
  navIcon(section==='fav'?1:0,264,121,1.8,hot());
  center(pool.length?T('noresults'):T('empty'),264,158,17,white,450,620);
  center(pool.length?T('clear'):section==='fav'?T('emptyFav'):section==='recent'?T('emptyRecent'):'RG52 Mini',264,183,12,muted,461);
  hit(65,157,400,40,accept);
  footer([['A',pool.length?T('clear'):T('back'),126,accept],['B',T('back'),106,back]]);
  return
 }else{
  const w=layout?284:492;
  for(let n=0;n<8;n++){
   const ix=offset+n,x=view[ix];if(!x)break;
   const y=70+n*23.4,active=ix===index;
   if(active)highlight(10,y,w,21.5);
   else edge('M16 '+(y+22)+'h'+(w-10),'#29292c',.48);
   if(x.isFolder){
    navIcon(1,27,y+10.7,.55,active?hot():white);
    right(romLabel(x.count),w-1,y+11,10,active?hot():muted,58,560)
   }else star(27,y+10.7,fav(x));
   write(x.title,40,y+11,active?12.2:11.85,active?white:'#d5d5da',w-(x.isFolder?104:combined?83:39),'left',active?640:475);
   if(combined)right(labelForSystem(x.sys),w+1,y+11,9,hot(),37,600);
   if(x.isFolder)hit(11,y,w,23,()=>{at(ix);accept()});
   else{hit(11,y,24,23,()=>{at(ix);mark()});hit(35,y,w-24,23,()=>ix===index?accept():at(ix))}
  }
  if(view.length>8){
   box(w+15,72,1.5,182,'#343437');
   const thumb=Math.max(6,182*8/view.length);
   box(w+14.5,72+offset/(view.length-8)*(182-thumb),2.4,thumb,hot())
  }
  if(layout)details(item)
 }
 const hints=[['A',item.isFolder?T('open'):T('play'),item.isFolder?108:78,accept],['B',T('back'),78,back]];
 if(!item.isFolder)hints.push(['Y',T('fav'),109,mark]);
 if(view.some(x=>!x.isFolder))hints.push(['X',T('random'),97,randomGame]);
 hints.push(['SELECT',T('search')+' / '+T('filters'),157,filters]);footer(hints)
}
function details(item){
 polygon(307,70,211,185,vert(70,255,[[0,skin[2]],[.35,skin[3]],[.8,'#0e0e10'],[1,'#1c1c1f']]),'#4c4d51',.7,10);
 path('M308 80l10 -10h55l-5 3h-48l-11 11Z',hot());
 edge('M516 230v14l-10 10h-43',tint(.89),1);
 aura(412,206,93,15,tint(.29));
 if(item.isFolder){
  navIcon(1,412,142,3.4,hot());
  center(item.title,412,200,14,white,177,640);
  edge('M316 216H508','#ffffff42',.6);
  center(T('folder')+'   /   '+romLabel(item.count),412,235,11,white,181);return
 }
 drawGamePreview(item)
}
function toolIcon(i){
 g.save();g.translate(109,152);
 const stroke=(s)=>edge(s,hot(),2.9);
 if(i===0)navIcon(2,0,0,2.1,hot());
 if(i===1){
  circle(0,0,21,null,hot(),2.3);circle(0,0,7,null,hot(),2.4);
  for(let n=0;n<6;n++){stroke('M7 0L17 12');g.rotate(Math.PI/3)}
 }
 if(i===2||i===3)navIcon(1,0,0,2.1,hot());
 if(i===4)navIcon(0,0,0,1.7,hot());
 if(i===5)for(let a of [0,1,2]){circle(0,-9,12,null,hot(),2.35);g.rotate(Math.PI*2/3)}
 if(i===6){stroke('M-25 -8Q0 -30 25 -8 M-17 1Q0 -15 17 1 M-9 10Q0 1 9 10');circle(0,18,3.8,hot())}
 if(i===7){round(-22,-18,44,36,3,null,hot(),2.4);stroke('M-21 11L-8 -3L1 6L10 -5L22 7');circle(-10,-9,3.2,hot())}
 g.restore()
}
function menus(){
 const rows=currentRows(),idx=cursor(),key=menuKey(),kind=paletteKind(key);
 frame(page==='device'?osLabels.get(page):osName(page),idx,rows.length);
 const cx=109,cy=152;
 polygon(10,71,193,184,vert(72,260,[[0,skin[2]],[.4,skin[3]],[1,skin[2]]]),palette?hot():'#505054',palette?1.4:.7,10);
 if(page==='system'&&key==='smartCPU')smartPreview();
 else if(page==='idleMenu')idlePreview();
 else if(page==='audioMenu'&&key==='noiseGate')gateMeter();
 else if(page==='led')lampPreview();
 else if(page==='panelMenu')panelSample(idx);
 else if(kind)appearancePreview(kind);
 else{
 for(let i=0;i<3;i++)circle(cx,cy,45+i*5,null,i===2?'#555559':'#39393e',.55);
 for(let a=0;a<60;a++){
  const phi=a*Math.PI/30,r=a%5?58:61;
  edge('M'+(cx+55*Math.sin(phi))+' '+(cy+55*Math.cos(phi))+'L'+(cx+r*Math.sin(phi))+' '+(cy+r*Math.cos(phi)),a%5?'#414145':hot(),a%5?.7:1.55)
 }
 aura(cx,cy,44,44,tint(.18));
 const icon={design:1,led:5,'Wi-Fi':6,scan:6,known:6,ScreenScraper:7,systems:4,refreshGames:4};
 if(key==='idleMenu')powerIcon('sleep',cx,cy);
 else if(key==='panelMenu'){round(cx-24,cy-18,48,31,3,null,hot(),2.6);edge('M109 165v8 M95 173h28',hot(),2.6)}
 else if(page==='power'||key==='power')powerIcon(key,cx,cy);
 else if(page==='apps')toolIcon(idx);
 else if(page==='audioMenu'||key==='audioMenu')gateIcon(cx,cy);
 else if(page==='device'&&osLabels.get(page)==='Wi-Fi')toolIcon(6);
 else if(key in icon)toolIcon(icon[key]);
 else if(key==='Bluetooth'||page==='Bluetooth'||page==='device'&&osLabels.get(page)==='Bluetooth'){
  g.save();g.translate(cx,cy);edge('M-16 -14L14 12L0 24V-24L14 -12L-16 14',hot(),2.9);g.restore()
 }else navIcon(3,cx,cy,2.04,hot());
 center(page==='apps'?rows[idx][1]:rows[idx][0],cx,232,12.2,white,170,600);
 }
 edge('M14 249h54l6 5H30',hot(),.8);flare(40,249,26,4);
 const limit=Math.min(8,rows.length),first=Math.max(0,Math.min(idx-3,rows.length-limit));
 const rh=Math.min(48,188/limit),start=163-limit*rh/2;
 rows.slice(first,first+limit).forEach(([label,val],n)=>{
  const i=first+n;
  const k=menusByPage[page][i],hasSwitch=page!=='device'&&page!=='quickTitle'&&adjustable.includes(k);
  const y=start+n*rh,yy=y+rh/2-1,active=i===idx&&!palette;
  const entry=page==='device'?!!k[2]:page!=='quickTitle'&&(!!menusByPage[k]||!!paletteKind(k)||k==='emuTitle'||k==='interfaceTheme'||k==='refreshGames');
  if(active)highlight(214,y,301,rh-2.6);
  else edge('M220 '+(y+rh-1)+'h289','#ffffff2a',.5);
  const leftTip=hasSwitch?choiceArrows(val,495,yy,11.8,570,103,active?hot():muted):0;
  write(k==='confirmOff'?T('confirmShort'):label,226,yy,12.3,active?white:'#dadadd',hasSwitch?leftTip-235:val?161:244,'left',active?620:490);
  if(typeof val==='boolean'){
   const checkX=hasSwitch?481:469;
   polygon(checkX,yy-7,14,14,'#090a0d',val?hot():muted,1,2);
   if(val)edge('M'+(checkX+3)+' '+yy+'l3 3 6 -7',hot(),1.7)
  }else right(val,hasSwitch||entry?495:501,yy,11.8,active||palette&&idx===i?hot():muted,103,570);
  if(!palette)hit(214,y,301,rh,()=>{positions[page]=i;accept()});
  if(hasSwitch||entry){
   if(!hasSwitch)edge('M502 '+(yy-3)+'l3 3 -3 3',active?hot():muted,1);
   if(hasSwitch&&!palette)hit(leftTip-13,y,26,rh,()=>{positions[page]=i;alter(-1)})
  }
 });
 if(palette){
  footer([['A',T('apply'),122,accept],['B',T('cancel'),106,back]]);
  write('L1 / R1',284,279.5,12,hot(),72);
  right(palette.kind==='theme'?T('shell'):T('grid'),496,279.5,11,white,130)
 }else{
  footer([['A',T('choose'),114,accept],['B',T('back'),106,back]]);
  if(page!=='design')right('RG52 Mini',496,279,10,muted,215)
 }
}

function overlay(){
 buttons=[];box(0,0,W,H,'#000000b5');
 const m=modal,list=m.type==='filters';
 if(m.type==='search'){m.backdrop=head;drawKeyboard();return}
 const y=list?35:83,h=list?230:131;
 buttons.push({x:0,y:0,w:W,h:H,run:back});
 shadow(16,'#000',()=>polygon(94,y,340,h,vert(y,y+h,[[0,'#26262a'],[.36,'#121215'],[1,'#0c0c0f']]),'#77777a',.84,12));
 hit(94,y,340,h,()=>{});
 edge('M96 '+(y+12)+'l11 -11h119',hot(),1.15);
 flare(180,y+1,46,5);
 write(m.title,111,y+21,14.4,white,268,'left',650);
 if(m.type!=='busy')edge('M409 '+(y+16)+'l10 10m0 -10l-10 10',muted,1.3);
 if(m.type!=='busy')hit(398,y,35,34,back);
 edge('M110 '+(y+37)+'h307',steel,.7);
 if(list){
  filterRows().forEach(([name,val],i)=>{
   const top=y+42+i*25;
   if(i===focusRow)highlight(106,top,316,23);
   write(name,118,top+12,11.8,white,147);
   right(i===5?'×':val,398,top+12,11.5,i===focusRow?hot():muted,119,580);
   const leftTip=i>0&&i<5?choiceArrows(val,398,top+12,11.5,580,119,i===focusRow?hot():muted):0;
   hit(106,top,316,24,()=>{focusRow=i;changeFilter(1)});
   if(leftTip)hit(leftTip-13,top,26,24,()=>{focusRow=i;changeFilter(-1)})
  });
  write(T('games')+'    '+view.length,116,245,11,hot(),130);
  polygon(287,232,133,23,'#2a2a2d','#646468');center(T('done'),354,244,11.6,white,116);
  hit(285,230,136,28,back)
 }else{
  if(m.type==='busy')busyRing();
  center(m.message,264,m.type==='busy'?163:143,12.6,white,302,550);
  const note=m.type==='padTest'?(padStatus||'RG52 Mini'):m.note;
  if(note)center(note,264,m.type==='busy'?185:162,10.4,m.type==='padTest'?hot():muted,308);
  const opts=m.type==='busy'?[]:m.type==='clear'?[T('cancel'),T(confirmCaption(m))]:m.type==='powerConfirm'?[T('cancel'),T(m.action)]:[m.type==='padTest'?'SELECT · '+T('done'):T('done')];
  opts.forEach((v,i)=>{
   const x=opts.length===1?191:112+i*157;
   if(i===m.choice)highlight(x,176,146,25);
   else polygon(x,176,146,25,'#232326');
   center(v,x+73,189,12,white,127);hit(x,174,146,29,()=>{m.choice=i;accept()})
  })
 }
}
// The two leaves move inside the opening between the existing rails.
// Their outer faces stay hidden under the header and the tab bar.
let topLeaf,bottomLeaf;
function makeLeaf(top){
 return surface(W,142,()=>{
  if(!top){g.translate(528,142);g.rotate(Math.PI)}
  box(0,0,528,142,vert(0,142,[[0,'#060607'],[.12,skin[1]],[.65,skin[3]],[.94,skin[2]],[1,'#080809']]));
  for(let side of [-1,1]){
   g.save();g.translate(264,0);g.scale(side,1);
   path('M17 0H264V126H111L90 106H52L16 70Z',line(43,60,219,168,[[0,skin[2]],[.41,blend(skin[1],'#676973',.28)],[.83,skin[2]],[1,skin[3]]]),'#09090a',1.8);
   edge('M18 72L52 107H90L111 128H264','#717174',.72);
   edge('M64 115H87L108 136H264',tint(.85),1.6);
   edge('M92 59H264M115 53H264','#141517',1);
   path('M150 80H238L213 105H125Z','#131316','#515258',.65);
   for(let j=0;j<9;j++)edge('M'+(136+j*9)+' 100l15 -15',j<3?hot():'#404144',3.3);
   for(const x of [115,249]){circle(x,111,3.2,'#0a0a0a','#606065',.6);edge('M'+(x-1.3)+' 112l2.6 -2','#55555a',1)}
   g.restore()
  }
  path('M196 0H332V72L298 106H230L196 72Z','#141518','#505158',.7);
  path('M201 0H327V70L296 101H232L201 70Z',vert(14,101,[[0,'#131315'],[1,'#393a3d']]),'#060608',1.3);
  edge('M209 76l22 22M319 76l-22 22',hot(),2.4);
  edge('M234 138h60',hot(),1.3);
  flare(266,138,56,5)
 })
}
function drawDoor(){
 if(!topLeaf){topLeaf=makeLeaf(true);bottomLeaf=makeLeaf(false)}
 const t=door.t,depth=((railBottom-railHeight)/2+1)*t;
 g.save();g.beginPath();g.rect(0,railHeight,W,railBottom-railHeight);g.clip();
 g.drawImage(topLeaf,0,railHeight+depth-142,W,142);
 g.drawImage(bottomLeaf,0,railBottom-depth,W,142);
 if(t>.94){g.globalAlpha=(t-.94)/.06;aura(264,H/2,157,12);flare(264,H/2,120,7);g.globalAlpha=1}
 g.restore()
}
function render(){
 if(loading)return;
 buttons=[];g=screenContext;g.setTransform(screenCanvas.width/W,0,0,screenCanvas.height/H,0,0);
 syncPreview();
 if(page==='home')prepareHome();
 if(_draw(15,!modal&&(page==='home'||(page==='games'&&door))?1:0)){drawMoving();return}
 cachedList=null;
 if(modal?.type==='launch'&&drawIntro(modal))return;
 if(modal?.type==='goodbye'){drawGoodbye(modal);return}
 if(modal?.type==='standby'){standby();return}
 if(modal?.type==='search'&&modal.backdrop===head&&modal.savedLayout===modal.layout&&_draw(19,1,'typing')){drawKeyboard(true);return}
 const powerUp=page==='power';
 if(powerUp)page=powerOrigin;
 if(page==='home'){prepareHome();paintHome()}
 else if(page==='stats')drawStats();
 else if(page==='games')gamesScreen();
 else menus();
 if(door)drawDoor();
 // The stationary fascia and its contact shadows are always above the moving leaves.
 box(0,railHeight,W,7,vert(railHeight,railHeight+7,[[0,'#000000c4'],[1,'#00000000']]));
 box(0,railBottom-6,W,6,vert(railBottom-6,railBottom,[[0,'#00000000'],[1,'#000000ad']]));
 header();
 if(powerUp){
  page='power';buttons=[];box(0,0,W,H,'#00000099');
  powerPanel(positions.power,modal?.type==='powerConfirm',modal?.choice)
 }else if(modal)overlay()
}

// Search works with the text input, the on-screen grid, or both.
const layouts={
 EN:['QWERTYUIOP','ASDFGHJKL','ZXCVBNM'],
 RU:['ЙЦУКЕНГШЩЗХЪ','ФЫВАПРОЛДЖЭ','ЯЧСМИТЬБЮЁ'],
 UK:['ЙЦУКЕНГШЩЗХЇ','ФІВАПРОЛДЖЄ','ЯЧСМИТЬБЮҐ'],
 DE:['QWERTZUIOPÜ','ASDFGHJKLÖÄ','YXCVBNMß'],
 PL:['QWERTYUIOP','ASDFGHJKL','ZXCVBNM','ĄĆĘŁŃÓŚŹŻ'],
 ES:['QWERTYUIOP','ASDFGHJKLÑ','ZXCVBNM','ÁÉÍÓÚÜ'],
 FR:['AZERTYUIOP','QSDFGHJKLM','WXCVBN','ÀÂÇÉÈÊËÎÏÔÙÛÜŒ'],
 PT:['QWERTYUIOP','ASDFGHJKLÇ','ZXCVBNM','ÁÀÃÂÉÊÍÓÔÕÚ'],
 CS:['QWERTZUIOP','ASDFGHJKL','YXCVBNM','ÁČĎÉĚÍŇÓŘŠŤÚŮÝŽ'],
 '123':['1234567890',".,-:;!?'/&", '()[]+_#@%$*', '"\\{}|<>^~`=','€£¥₽№°±×÷…–']
};
function search(){
 const names=[...new Set(['EN',codes[prefs.lang].toUpperCase(),'123'])];
 modal={type:'search',title:T('search'),names,layout:0,row:1,col:0,grid:false};
 q.hidden=false;q.value=filter.q;q.focus();q.select();update()
}
function keyRows(){
 const m=modal;
 return [...layouts[m.names[m.layout]].map(s=>[...s]),[...(m.names.length>2?['layout']:[]),'symbols','space','erase','search']]
}
function keyLabel(k){
 if(modal.secret&&k==='search')return 'OK';
 if(k==='symbols')return modal.names[modal.layout]==='123'?'ABC':'123 #?!';
 if(k==='layout')return modal.names[nextLetters(modal)];
 if(k==='erase')return '←';
 return T(k)
}
function selectedKey(){return keyRows()[modal.row][modal.col]}
function keyDirection(x,y){
 const m=modal,rows=keyRows(),n=rows[m.row].length;
 m.grid=true;
 if(x)m.col=mod(m.col+x,n);
 else{
  m.row=mod(m.row+y,rows.length);
  m.col=Math.floor((m.col+.5)*rows[m.row].length/n)
 }
 update()
}
function nextLetters(m){
 const i=m.names[m.layout]==='123'?(m.letters??0):m.layout;
 const next=mod(i+1,m.names.length);
 return m.names[next]==='123'?mod(next+1,m.names.length):next
}
function typeKey(k){
 const m=modal;
 if(k==='search'){exitSearch(true);return}
 m.grid=true;
 if(k==='layout'||k==='symbols'){
  const numeric=m.names[m.layout]==='123';
  if(k==='symbols' || m.names.length===2){
   if(!numeric){
    m.letters=m.layout;m.letterRow=m.row;m.letterCol=m.col;
    m.layout=m.names.indexOf('123');m.row=m.col=0
   }else{
    m.layout=m.letters??0;m.row=m.letterRow??0;m.col=m.letterCol??0
   }
  }else{
   m.layout=nextLetters(m);m.row=m.col=0
  }
 }else{
  let a=q.selectionStart,b=q.selectionEnd;
  if(k==='erase'&&a===b)a=Math.max(0,a-1);
  if(k==='erase'||q.value.length-(b-a)<q.maxLength)q.setRangeText(k==='erase'?'':k==='space'?' ':k,a,b,'end')
 }
 q.focus({preventScroll:true});update()
}
function exitSearch(apply){
 if(modal?.secret){
  const value=q.value;q.value='';q.select();q.maxLength=64;q.hidden=true;modal=null;
  if(optionJob)optionReply(apply?value:'');update();return
 }
 if(apply){filter.q=q.value.trim();setView()}
 q.hidden=true;screenCanvas.focus({preventScroll:true});modal=null;update()
}
function drawKeyboard(reuse=false){
 const m=modal,rows=keyRows(),rh=137/rows.length;
 hit(0,0,W,H,back);
 if(!reuse){
 polygon(58,18,412,260,vert(18,278,[[0,skin[2]],[.26,skin[3]],[1,'#0c0c10']]),skin[1],1,11);
 hit(58,18,412,260,()=>q.focus());
 edge('M60 29l9 -9h144',hot(),1.35);flare(145,20,45,5);
 write(m.title,76,36,14.4,white,260,'left',630);
 right(m.names[m.layout],450,36,12,hot(),64,650);
 polygon(74,51,380,33,'#070709',hot(),1,5);m.savedLayout=m.layout;_draw(20,1,'typing')
 }
 write((m.secret?'*'.repeat(Math.min(36,q.value.length)):q.value)+'|',82,67,13,white,360);
 rows.forEach((row,r)=>{
  const w=Math.min(r===rows.length-1?96:40,384/row.length);
  row.forEach((k,c)=>{
   const y=91+rh*r,x=264-row.length*w/2+w*c,active=r===m.row&&c===m.col;
   if(active)highlight(x+2,y,w-4,rh-4);
   else if(k==='symbols')polygon(x+2,y,w-4,rh-4,blend(skin[3],colors[0],.13),hot(),.7,4);
   else polygon(x+2,y,w-4,rh-4, k==='search'?blend(skin[3],colors[0],.25):'#ffffff0c',k==='search'?hot():'#ffffff43',.65,4);
   center(keyLabel(k),x+w/2,y+rh/2-2,k.length===1?13.5:11.5,active||k==='search'||k==='symbols'?hot():white,w-11,610);
   hit(x,y,w,rh,()=>{m.row=r;m.col=c;typeKey(k)})
  })
 });
 edge('M74 233H454','#ffffff31',.65);
 let x=75;
 const letters=m.names.length>2;
 for(const [key,label,w,fn] of [['B',T('cancel'),letters?87:104,back],
   ...(letters?[['X',keyLabel('layout'),57,()=>typeKey('layout')]]:[]),
   ['L1',keyLabel('symbols'),93,()=>typeKey('symbols')],['Y','←',43,()=>typeKey('erase')],
   ['START',m.secret?'OK':T('search'),letters?99:139,()=>exitSearch(true)]]){
  const d=key.length>1?18:9;badge(x+d,253,key);write(label,x+d*2+4,253,10.6,key==='L1'?hot():white,w-2*d-10);
  hit(x,236,w,36,fn);x+=w
 }
}

// All power actions stay in the local mock-up.
let powerOrigin='settings';
function powerMenu(){
 if(modal||palette||door||page==='power')return;
 powerOrigin=page;page='power';positions.power=0;update()
}

function powerIcon(action,x,y,scale=1,color=hot()){
 g.save();g.translate(x,y);g.scale(scale,scale);
 if(action==='sleep')edge('M6 -20A21 21 0 1 0 20 9A19 19 0 0 1 6 -20Z',color,2.7);
 else if(action==='restart')edge('M-16 -10A19 19 0 1 1-18 7M-17 -21v12h12',color,2.7);
 else edge('M-10 -16A20 20 0 1 0 10 -16M0 -23V0',color,3);
 g.restore()
}
function standby(){
 if(modal.action==='shutdown'&&prefs.intros&&drawIntro(modal))return;
 box(0,0,W,H,'#030304');powerIcon(modal.action,264,111);
 center(modal.title,264,158,17,white,380,620);
 center('RG52 Mini',264,183,11.5,muted,380);
 badge(217,222,'A');center(T('resume'),277,222,11.5,white,88);
 hit(0,0,W,H,wake)
}

// Browser standard mapping. Poll only while a controller is connected and visible.
const padKeys=['A','B','X','Y','L1','R1','L2','R2','SELECT','START','L3','R3','↑','↓','←','→'];
let padFrame=0,padID=-1,previous=[],repeatAt=0,lastDir='',padStatus='';
function padAction(key){
 if(door||loading)return;
 if(modal?.type==='padTest'){
  if(key==='SELECT')back();
  return
 }
 if(key==='B'){back();return}
 if(key==='A'){accept();return}
 if(modal?.type==='search'){
  if(key==='START')exitSearch(true);
  if(key==='X')typeKey('layout');
  if(key==='L1')typeKey('symbols');
  if(key==='Y')typeKey('erase');
  if(key==='R1')typeKey('space');
  return
 }
 if(modal?.type==='filters'&&key==='SELECT'){back();return}
 if(palette&&(key==='L1'||key==='R1')){
  previewColor(palette.kind,palette.pick<0?(key==='L1'?20:0):mod(palette.pick+20,40));return
 }
 if(modal||palette)return;
 if(page==='home'&&key==='START')openPage(3);
 else if(page==='games'){
  if(key==='SELECT')filters();
  if(key==='START')search();
  if(key==='Y')mark();
  if(key==='X')randomGame();
  if(key==='L1'||key==='R1')at(index+(key==='L1'?-8:8))
 }
}

function recordLaunch(game){
 const old=prefs.plays[game.id];
 prefs.plays[game.id]={count:(old?.count||0)+1,last:Date.now()};
 save();
 if(!prefs.intros){launchNative(game);return}
 modal={type:'launch',title:game.title,game,start:performance.now()};
 update()
}
let stats,statsCol=0,statsRow=0,fromStats=false;
function refreshStats(){
 const games=[],platformTotals=new Map();
 let total=0;
 for(const [id,count] of Object.entries(prefs.playMS||{})){
  const last=prefs.plays[id]?.last||0;
  const game=gamesByID.get(id);if(!game||!count)continue;
  const sys=game.sys;
  games.push({game,sys,title:game.title,count,last});
  if(!platformTotals.has(sys))platformTotals.set(sys,{sys,title:labelForSystem(sys),count:0,last:0});
  const platform=platformTotals.get(sys);
  platform.count+=count;platform.last=Math.max(last,platform.last);total+=count
 }
 const leaders=rows=>rows.sort((a,b)=>b.count-a.count||b.last-a.last).slice(0,3);
 stats={ms:Object.values(prefs.playMS||{}).reduce((a,b)=>a+b,0),total,unique:games.length,columns:[leaders(games),leaders([...platformTotals.values()])]};
 statsRow=Math.max(0,Math.min(statsRow,stats.columns[statsCol].length-1))
}
function selectedStat(){return stats.columns[statsCol][statsRow]}
function statsDescription(){
 const entry=selectedStat();return entry?entry.title+' · '+playLabel(entry.count):T('noStats')
}
function statsMove(x,y){
 if(!stats.total)return;
 if(x)statsCol=1-statsCol;
 const len=stats.columns[statsCol].length;
 statsRow=y?mod(statsRow+y,len):Math.min(statsRow,len-1);update()
}
function openStat(){
 const entry=selectedStat();
 if(!entry){back();return}
 fromStats=true;listFor(entry.sys);
 if(entry.game){
  const game=entry.game;
  for(const name of game.directory?.split('/')||[]){
   const dir=view.find(x=>x.isFolder&&x.title===name);
   if(dir)enterFolder(dir)
  }
  setView(game.id)
 }
 update()
}
function drawStats(){
 frame(T('stats'),0,0);
 right(T('totalPlay')+'   '+playLabel(stats.ms,true),514,54,11.5,hot(),296,600);
 // Summary and two independent top-three lists.
 if(!stats.total){
  navIcon(4,264,128,2.7,hot());
  center(T('noStats'),264,183,14,white,460,600);
  footer([['B',T('back'),108,back]]);return
 }
 stats.columns.forEach((rows,col)=>{
  const left=10+col*259;
  polygon(left,73,249,181,vert(73,254,[[0,skin[2]],[.44,skin[3]],[1,'#0a0a0dbb']]),'#ffffff42',.65,8);
  write(T(col?'leaderSystem':'leaderGame'),left+11,88,11.8,white,223,'left',610);
  edge('M'+(left+10)+' 100h226','#ffffff3b',.65);
  const top=rows[0];
  const art=top.game?.art&&imageFor(top.game.art);
  rows.forEach((row,i)=>{
   const lead=i===0,y=lead?104:137+i*38,h=lead?65:34;
   const active=col===statsCol&&i===statsRow,x=left+(lead?70:11),width=left+237-x;
   if(active)highlight(left+5,y,239,h);
   if(lead){
     if(art?.naturalWidth)fit(art,left+39,137,47,54);
     else emblem(ids.indexOf(top.sys),left+39,137,50,30,1,top.sys)
    write(row.title,x,y+14,13,white,width,'left',650);
    write(playLabel(row.count),x,y+39,16.3,hot(),width,'left',660);

   }else{
    write('0'+(i+1),x,y+13,10,hot(),18,'left',620);
    write(row.title,x+24,y+13,11.4,white,width-113,'left',550);
    right(playLabel(row.count),x+width,y+13,11.5,hot(),85,640)
   }
   const bar=y+h-7;
   box(x,bar,width,1.9,'#ffffff28');box(x,bar,Math.max(1,width*row.count/stats.total),1.9,hot());
   hit(left+5,y,239,h,()=>{statsCol=col;statsRow=i;openStat()})
  })
 });
 footer([['A',T('open'),104,accept],['B',T('back'),94,back]]);
 right(T('uniqueGame')+'   '+stats.unique,497,279,10.6,muted,196)
}

// A short interstitial on launch, with a matching power-down sequence.
let introID=0,warmAfter=0;
function drawIntro(m){
 const game=m.game,t=clamp((performance.now()-m.start)/(game?1750:1500));
 if(t>=1){
  if(!game)return false;
  if(!m.queued){m.queued=true;launchNative(game)}
 }
 // Show the launch panel at full brightness from its first frame.
 const k=1;
 const w=264*k;
 if(!game)box(0,0,W,H,'#050508');
 if(k>.01){
  g.save();g.globalAlpha=k;
  if(game&&!m.cached)m.cached=++introID;
  const introKey=String(m.cached);
  if(!game||!_draw(19,1,introKey)){
  box(0,0,W,H,vert(0,H,[[0,skin[2]],[.42,'#090a0d'],[.56,'#08090c'],[1,skin[3]]]));
  aura(264,146,185,92,tint(.18));
  for(const side of [1,-1]){
   g.save();g.translate(264,side>0?0:H);g.scale(1,side);
   path('M-264 0H264V33H121L106 48H-106L-121 33H-264Z',vert(0,48,[[0,skin[1]],[.08,skin[2]],[1,skin[3]]]),'#101014',1);
   edge('M-264 32H-120L-105 47H105L120 32H264',skin[1],1);
   edge('M-92 47H92',hot(),1.4);flare(0,47,64,5);
   g.restore()
  }
  center(game?labelForSystem(game.sys):'dArkOS',264,25,16,white,168,690);
  if(game)emblem(ids.indexOf(game.sys),264,113,102,57,1,game.sys);
  else powerIcon(m.action,264,113,1.2);
  center(game?game.title:T(m.action==='restart'?'restarting':'stopping'),264,166,19,white,427,660);
  if(game)center(playLabel(prefs.playMS?.[game.id]),264,196,11.7,hot(),310,550);
  if(game)_draw(20,1,introKey)
  }
  for(let i=0;i<32;i++){
   const lit=reduce.matches||i<32*(game?t:1-t);
   const x=137+i*8;path('M'+x+' 225l3 -7h6l-3 7Z',lit?hot():'#ffffff23')
  }
  center(game?'dArkOS    /    '+'RG52 Mini':'RG52 Mini',264,272,11,muted,270,570);
  g.restore()
 }
 if(!game&&!reduce.matches){
  box(0,0,264-w,H,'#050508');box(264+w,0,264-w,H,'#050508')
 }
 hit(0,0,W,H,back);if(!m.queued&&(game||!modal?.sent))requestFrame();return true
}

function openPage(id){
 tab=id;page=['home','stats','apps','settings'][id];
 if(page==='stats'){statsCol=statsRow=0;refreshStats()}
 update()
}
function pickMenu(i){
 positions[page]=i;update()
}
function alter(step){
 const key=menuKey();
 if(page==='idleMenu'){changeIdle(key,step);return}
 if(page==='audioMenu'){changeGate(key,step);return}
 if(page==='led'){changeLED(key,step);return}
 if(page==='panelMenu'){adjustDisplay(key,step);return}
 if(key==='smartCPU'){changeSmart();return}
 if(key==='confirmOff'){prefs.confirmOff=prefs.confirmOff===false;save();update();return}
 if(key==='holdPower'){prefs.directOff=!prefs.directOff;save();update();return}
 if(key in indicators){changeIndicator(key,step);return}
 if(key==='systems'){cycleSystems(step);return}
 if(key==='language')prefs.lang=mod(prefs.lang+step,languages.length);
 else if(key==='history'){modal={type:'clear',title:T('history'),message:T('erase'),choice:0};update();return}
 else{
  const k={layout:'covers',effects:'shutters',sound:'sound',systems:'all',videos:'videos',intros:'intros'}[key];prefs[k]=!prefs[k];
  if(k==='sound')sound(true)
 }
 options();save();update()
}
function filters(){
 if(page!=='games'||modal)return;
 focusRow=0;modal={type:'filters',title:T('filters'),choice:0};update()
}
function changeFilter(step){
 if(!focusRow){search();return}
 if(focusRow===1)filter.sort=mod(filter.sort+step,5);
 if(focusRow===2)filter.genre=mod(filter.genre+step,genres.length);
 if(focusRow===3)filter.players=mod(filter.players+step,3);
 if(focusRow===4)filter.fav=!filter.fav;
 if(focusRow===5){filter=fresh();modal=null}
 setView();update()
}
function info(message,note){
 modal={type:'info',title:'RG52 Mini',message,note,choice:0};update()
}
function accept(){
 if(modal){
  if(modal.handler){const m=modal;modal=null;m.handler(!!m.choice);update();return}
  if(modal.tool){confirmSystem();return}
  if(modal.type==='filters'){changeFilter(1);return}
  if(modal.type==='search'){typeKey(selectedKey());return}
  if(modal.type==='standby'){wake();return}
  if(modal.type==='powerConfirm'&&modal.choice){
   const action=modal.action;modal=null;finishPower(action);return
  }
  if(modal.type==='clear'&&modal.choice===1){prefs.recent=[];prefs.clearedAt=Date.now();save()}
  modal=null;update();return
 }
 if(page==='home'){
  if(inMenu){openPage(tab);return}
  animation=null;pos=target=mod(target,systems.length);
  slideDoor(()=>listFor(ids[target]));

 }else if(page==='games'){
  const game=view[index];
  if(!game){if(pool.length){filter=fresh();setView();update()}else back();return}
  if(game.isFolder){enterFolder(game);return}
  prefs.cursor[cursorKey()]=game.id;
  prefs.recent=[game.id,...prefs.recent.filter(x=>x!==game.id)].slice(0,40);
  if(section==='recent')setView(game.id);
  recordLaunch(game)
 }else if(page==='stats')openStat();
 else if(palette)finishPalette(true);
 else{
  const key=menuKey();
  if(page==='quickTitle'){toggleQuick(key);return}
  if(page!=='apps'&&deviceTool(key))return;
  if(key==='power')powerMenu();
  else if(page==='power'&&(key==='sleep'||prefs.confirmOff===false))finishPower(key);
  else if(page==='power'){modal={type:'powerConfirm',title:T('power'),action:key,choice:1,message:T(key)+'?',note:'dArkOS'};update()}
  else if(key==='Controller Tester'){modal={type:'padTest',title:T('testPad'),message:T('hold'),choice:0};update()}
  else if(paletteKind(key))previewColor(paletteKind(key));
  else if(page==='apps')runTool(key);
  else if(key==='resetLCD')resetDisplay();
  else if(menusByPage[key]){page=key;if(page==='panelMenu')readDisplay();update()}
  else if(adjustable.includes(key)||key==='history')alter(1);
  else if(key==='about')info('AISLPC RG52 Mini','dArkOS  ·  RK3562');
  else runTool(key)
 }
}
function back(){
 if(modal?.handler){const f=modal.handler;modal=null;f(false);update();return}
 if(!modal&&page==='device'){optionBack();return}
 if(!modal&&page==='led'&&optionLedBack){ledDemo=false;applyLights();page=optionLedBack;optionLedBack='';update();return}
 if(modal?.type==='standby'){wake();return}
 if(modal?.type==='search'){exitSearch(false);return}
 if(modal){modal=null;update();return}
 if(page==='power'){page=powerOrigin;update();return}
 if(page==='games'){
  if(folders.length){leaveFolder();return}
  save();
  if(fromStats){fromStats=false;page='stats';refreshStats();update();return}
  slideDoor(()=>{page='home';tab=0;inMenu=false})
 }else if(palette)finishPalette(false);
 else if(inOS()){page=foldersOS.get(page);update()}
 else if(page==='led'){ledDemo=false;applyLights();page='design';update()}
 else if(page==='quickTitle'){page='system';update()}
 else if(menusByPage.settings.includes(page)){page='settings';update()}
 else{
  inMenu=false;tab=0;page='home';
  update()
 }
}
function randomGame(){
 const choices=[];
 view.forEach((g,i)=>{if(!g.isFolder&&i!==index)choices.push(i)});
 if(choices.length)at(choices[Math.floor(Math.random()*choices.length)])
}
function dir(x,y){
 if(modal){
  if(modal.type==='search'){keyDirection(x,y);return}
  if(modal.type==='filters'){if(y)focusRow=mod(focusRow+y,6);else changeFilter(x)}
  else if(modal.type==='clear'||modal.type==='powerConfirm')modal.choice=1-modal.choice;
  update();return
 }
 if(page==='home'){
  if(y>0)selectTab(tab||1);
  else if(y<0){inMenu=false;tab=0;update()}
  else move(x)
 }else if(page==='games')at(index+(y||x*8));
 else if(page==='power'){if(x)pickMenu(mod(cursor()+x,3))}
 else if(page==='stats')statsMove(x,y);
 else if(palette)gridMove(x,y);
 else if(x&&page==='quickTitle')toggleQuick(menuKey());
 else if(x&&adjustable.includes(menuKey()))alter(x);
 else if(x&&paletteKind(menuKey()))previewColor(paletteKind(menuKey()));
 else pickMenu(mod(cursor()+(y||x),currentRows().length))
}

let initial=true,videoJob=null;
const videoSource=item=>item?.video;
function syncPreview(){
 const choice=page==='games'&&layout&&prefs.videos&&!modal&&!door&&view[index];
 const src=choice?.video;
 if(videoJob?.src===src)return;
 _host('video','');videoJob=src?{src,at:now+1000,started:false}:null
}
function drawClip(){return !!videoJob?.playing}
function boot(){
 setIdleTimers();syncSmart();
 initLights();importAudio(true);emuInit();
 const previous=prefs.system||'psp';
 indexCatalog();
 const existing=new Set(bySystem.keys());
 const main=['arcade','psx','n64','psp','dreamcast','gba','ports'];
 const ordered=main.filter(x=>existing.has(x));extra.splice(0,extra.length,...[...existing].filter(x=>!main.includes(x)).sort());
 if(!ordered.length)prefs.all=true;
 tools.splice(0,tools.length,...appGames.map(x=>x.title),'Controller Tester');
 const prior=prefs.plays||{};prefs.plays={};
 const history=[];
 prefs.fav=[];prefs.removed=[];
 for(const item of catalog){
  if(item.favorite&&!prefs.removed.includes(item.id)&&!prefs.fav.includes(item.id))prefs.fav.push(item.id);
  if(item.count||prior[item.id])prefs.plays[item.id]=prior[item.id]?.count>=item.count?prior[item.id]:{count:item.count,last:item.last};
  if(item.last>0)history.push(item)
 }
 if(initial){
  const since=prefs.clearedAt||0;
  prefs.recent=history.filter(x=>x.last>since).sort((a,b)=>b.last-a.last).slice(0,40).map(x=>x.id)
 }
 initial=false;
 options();pos=target=Math.max(0,ids.indexOf(previous));
 ratio=3;loading=false;cache();applyLights();update()
}
function liveSystems(){
 const shown=new Set(visiblePool());
 const main=baseIDs.filter(x=>shown.has(x));
 return [...main,...groups,...extra.filter(x=>shown.has(x)&&!groups.includes(x))]
}
function inputKey(key){
 if(modal?.type==='goodbye')return;
 if(key==='POWER'&&!door&&!loading){powerHeld();return}
 if(door||loading||modal?.type==='launch'||modal?.type==='busy')return;
 if(modal?.type==='padTest'){padStatus=key;requestFrame();if(key==='SELECT')back();return}
 if(key==='START'&&!modal&&!optionJob&&page!=='home'&&page!=='games'){
  if(palette)finishPalette(false);
  if(page==='led'||optionLedBack){ledDemo=false;applyLights()}
  optionLedBack='';optionStack.length=0;delete menusByPage.device;osLabels.delete('device');
  inMenu=fromStats=false;openPage(0);return
 }
 if(key==='SELECT'&&page==='home'&&!modal){
  const recent=ids.indexOf('recent');
  if(recent>=0){
   tab=0;inMenu=fromStats=false;animation=null;pos=target=recent;
   slideDoor(()=>listFor('recent'))
  }
  return
 }
 if(key==='LEFT'||key==='RIGHT')dir(key==='LEFT'?-1:1,0);
 else if(key==='UP'||key==='DOWN')dir(0,key==='UP'?-1:1);
 else padAction(key)
}
function frameAt(time,key,changed,volume=-1,light=-1,pulse=0){
 now=time;optionTick();
 meterTick(now,volume,light,pulse);
 if(page==='led'&&!modal&&(ledDemo||prefs.lamps.level)&&prefs.lamps.effect&&now>=ledRefresh){
  ledRefresh=now+100;dirty=true
 }
 if(changed){statusData=changed;if(head)head=surface(W,railHeight+6,topPanel);dirty=true}
 if(key){warmAfter=now+350;inputKey(key)}
 if(page==='panelMenu'&&!key&&light>=0&&light!==panelData[0]){panelData[0]=light;dirty=true}
 if(videoJob&&!videoJob.started&&now>=videoJob.at){
  // The key above can change the selection on the exact expiry frame.
  const due=videoJob;
  syncPreview();
  if(due===videoJob){due.started=true;_host('video',due.src)}
 }
 if(modal?.type==='busy'&&modal.spinStep!==Math.floor(now/85))dirty=true;
 if(!dirty){
  if(page==='design'&&!palette&&!modal&&now>=warmAfter&&
    (homeSkin!==skin||homeColors!==colors))prepareHome();
  return false
 }
 dirty=false;tick(now);
 _host('motion',door?2:animation?1:0);
 return true
}
function videoReady(ready){if(videoJob){videoJob.playing=ready;requestFrame()}}
function launchNative(game){
 timedGame=game.id&&gamesByID.has(game.id)?game.id:null;
 prefs.hudOS={clock:displayOS.clock,battery:displayOS.battery};
 prefs.system=ids[mod(target,ids.length)];save();_host('launch',game.ref)
}
function runTool(key){systemRequest(key)}


// SDL can restart its time base when the emulator releases the display.
function resumeNative(){
 syncSmart();
 if(modal?.type==='launch')modal=null;
 importAudio(true);applyLights();videoJob=null;meter=null;lastVolume=lastLight=-1;
 raf=0;update()
}

// Keep the original drawCard transforms and painter's order. Only the destination changes.
let cachedHead,cachedRail,cachedCount,headKey,railKey,countKey,cachedShine,cachedList,cacheBase;
const symbolTiles=new Map();
const acceleratedScreen={
 globalAlpha:1,y:0,
 drawImage(c,x,y,w,h){blit(c,x,y+this.y,w,h,this.globalAlpha)}
};
function blit(c,x,y,w,h,a=1,t=0,b=1){_draw(16,c.obj,x,y,w,h,a,t,b)}
function cardEmblem(i,x,y,w,h,a){
 if(g!==acceleratedScreen)return emblem(i,x,y,w,h,a);
 const id=ids[i];
 if(groups.includes(id)){
  if(!symbolTiles.has(id))symbolTiles.set(id,surface(72,72,()=>emblem(i,36,36,60,60)));
  sprite(symbolTiles.get(id),x,y,w*1.2,h*1.2,a);return
 }
 if(localMarks.includes(id))return localMark(id,x,y,w,h,a);
 const img=imageFor('/roms/themes/es-theme-nes-box/'+id+'/system.png');
 if(img.complete&&img.naturalWidth)fit(img,x,y,w,h,a);
 else localMark(id,x,y,w,h,a)
}
function drawMoving(){
 if(cacheBase!==bg){cacheBase=bg;symbolTiles.clear();cachedHead=cachedCount=cachedRail=cachedList=cachedShine=null}
 if(!topLeaf){topLeaf=makeLeaf(true);bottomLeaf=makeLeaf(false)}
 if(page==='home'){
  cachedList=null;
  blit(bg,0,0,W,H);
  g=acceleratedScreen;g.y=H/2-131;
  const order=[];
  for(let j=Math.floor(pos)-3;j<=Math.floor(pos)+4;j++)if(Math.abs(j-pos)<4)order.push(j);
  order.sort((a,b)=>Math.abs(b-pos)-Math.abs(a-pos));
  for(const j of order)drawCard(j);
  g=screenContext;
  const focus=inMenu?tab:0;
  if(!cachedRail||railKey!==focus){
   railKey=focus;cachedRail=surface(W,railHeight+8,()=>{g.translate(0,8-railBottom);homeRail();lowerShade()})
  }
  blit(cachedRail,0,railBottom-8,W,railHeight+8)
 }else{
  if(!cachedList||cachedList.job!==door)cachedList={job:door,img:surface(W,H,()=>gamesScreen())};
  blit(cachedList.img,0,0,W,H);
 }
 if(door){
  const depth=((railBottom-railHeight)/2+1)*door.t;
  blit(topLeaf,0,railHeight,W,depth,1,1-depth/142,1);
  blit(bottomLeaf,0,railBottom-depth,W,depth,1,0,depth/142);
  if(door.t>.94){
   if(!cachedShine)cachedShine=surface(324,28,()=>{aura(162,14,157,12);flare(162,14,120,7)});
   blit(cachedShine,102,H/2-14,324,28,(door.t-.94)/.06)
  }
  if(page!=='home') {
   if(!bottomShade)bottomShade=surface(W,6,()=>{g.translate(0,6-railBottom);lowerShade()});
   blit(bottomShade,0,railBottom-6,W,6)
  }
 }
 if(!cachedHead||headKey!==head){
  headKey=head;cachedHead=surface(W,railHeight+7,()=>{
   box(0,railHeight,W,7,vert(railHeight,railHeight+7,[[0,'#000000c4'],[1,'#00000000']]));
   g.drawImage(head,0,0,W,railHeight+6)
  })
 }
 blit(cachedHead,0,0,W,railHeight+7);
 const count=romCount();
 if(!cachedCount||countKey!==count){countKey=count;cachedCount=surface(96,26,()=>center(romLabel(count),48,14.7,13.3,white,85,635))}
 blit(cachedCount,W/2-48,0,96,26)
}
let bottomShade=null;
function lowerShade(){box(0,railBottom-6,W,6,vert(railBottom-6,railBottom,[[0,'#00000000'],[1,'#000000ad']]))}


// A separate overlay, animated independently of the current menu, list or video.
let meter=null,lastVolume=-1,lastLight=-1;
function meterPlate(kind,value){
 const bright=kind===1;
 return surface(224,40,()=>{
  polygon(2,4,220,34,'#000000ac','#000000c0',1,8);
  polygon(2,2,220,34,vert(2,36,[[0,'#44444a'],[.11,skin[2]],[.78,skin[3]],[1,'#09090a']]),'#99999f',.55,8);
  polygon(4,4,216,30,'#06070ae6',tint(.72),.65,7);
  path('M5 11L11 5H38L32 33H5Z',tint(.16));
  edge('M38 6L32 32M177 6L171 32','#ffffff36',.65);
  if(bright){
   circle(20,19,4.6,null,hot(),1.7);
   edge('M20 9v2M20 27v2M10 19h2M28 19h2M13 12l1.5 1.5M25.5 24.5L27 26M13 26l1.5 -1.5M25.5 13.5L27 12',hot(),1.6)
  }else{
   path('M10 16H14L19 11V27L14 22H10Z',hot());
   if(value===0)edge('M23 16L29 22M29 16L23 22',hot(),1.7);
   else{
    edge('M22.5 15Q26.5 19 22.5 23',hot(),1.7);
    if(value>49)edge('M25.5 12Q33 19 25.5 26',hot(),1.55)
   }
  }
  for(let i=0;i<25;i++)box(43+i*5,13,3.8,12,'#33353c');
  center(value+'%',195,19,13.2,white,37,650);
  edge('M15 35H81M153 3H211',hot(),.9);flare(63,35,22,3.2);
 })
}
function meterFill(){
 return surface(125,12,()=>{
  const col=vert(0,12,[[0,'#fff'],[.12,hot()],[1,colors[0]]]);
  for(let i=0;i<25;i++)box(i*5,0,3.8,12,col)
 })
}
function meterTick(t,volume,light,pulse=0){
 let kind=-1;
 if(volume>=0){if(lastVolume>=0&&lastVolume!==volume)kind=0;lastVolume=volume}
 if(light>=0){if(lastLight>=0&&lastLight!==light||pulse)kind=1;lastLight=light}
 if(meter&&t-meter.touch>=1450){meter=null;_draw(17,0)}
 if(kind!==-1){
  const value=kind?light:volume,prev=meter?.kind===kind?meter:null;
  meter={kind,value,born:prev?prev.born:t,touch:t,from:prev?prev.level:value,level:prev?prev.level:value,plate:null}
 }
 if(!meter)return;
 const m=meter,age=t-m.touch;
 if(m.theme!==bg){
  m.theme=bg;m.plate=meterPlate(m.kind,m.value);m.fill=meterFill()
 }
 const enter=clamp((t-m.born)/155),exit=clamp((age-1220)/230);
 const visibility=(1-(1-enter)**3)*(1-exit*exit);
 m.level=m.from+(m.value-m.from)*(1-(1-clamp(age/112))**3);
 if(!_draw(17,enter<1||exit>0||age<112?1:0))return;
 const y=38-12*(1-visibility);
 _draw(18,m.plate.obj,152,y,224,40,visibility,0,1,1);
 if(m.level>0)_draw(18,m.fill.obj,195,y+13,125*m.level/100,12,visibility,0,1,m.level/100)
}

// Indicator overrides take precedence over the ES settings.
vocabulary('clockHUD batteryHUD iconHUD stockMenu backStock',
 'Часы|Батарея|Значок|Стандартное меню|Вернуться в dArkOS?',
 'Clock|Battery|Icon|Standard menu|Return to dArkOS?',
 'Годинник|Батарея|Значок|Меню dArkOS|Повернутися до dArkOS?',
 'Uhr|Akku|Symbol|dArkOS-Menü|Zurück zu dArkOS?',
 'Zegar|Bateria|Ikona|Menu dArkOS|Wrócić do dArkOS?',
 'Reloj|Batería|Icono|Menú dArkOS|¿Volver a dArkOS?',
 'Horloge|Batterie|Icône|Menu dArkOS|Revenir à dArkOS ?',
 'Relógio|Bateria|Ícone|Menu dArkOS|Voltar ao dArkOS?',
 'Hodiny|Baterie|Ikona|Menu dArkOS|Zpět do dArkOS?');
const indicators={clockHUD:['os','on','off'],batteryHUD:['os','icon','text','off']};
const displayOS={clock:true,battery:'text',hidden:[]};
function indicatorValue(k){
 const value=prefs[k];
 if(!value||value==='os')return 'dArkOS';
 if(value==='icon')return T('iconHUD');
 if(value==='text')return T('iconHUD')+' + %';
 return T(value)
}
function changeIndicator(k,step){
 const a=indicators[k];
 prefs[k]=a[mod(Math.max(0,a.indexOf(prefs[k]))+step,a.length)];
 if(head)head=surface(W,railHeight+6,topPanel);
 save();update()
}
function visibleStatus(){
 let clock=prefs.clockHUD,battery=prefs.batteryHUD;
 if(!clock||clock==='os')clock=displayOS.clock?'on':'off';
 if(!battery||battery==='os')battery=displayOS.battery;
 return [clock==='on',battery==='icon'||battery==='text'?battery:'off']
}
function chargeBolt(x,y){
 g.save();g.translate(x,y);
 path('M1 -6.5L-4 .8H-.6L-1.6 6.5L4 -.9H.55L2 -6.5Z',white,'#07080a',1.8);
 path('M1 -6.5L-4 .8H-.6L-1.6 6.5L4 -.9H.55L2 -6.5Z',white);
 g.restore()
}
function realStatus(){
 const [clock,battery]=visibleStatus();
 let x=522;
 if(clock){text(timeNow(),x-15,18,14,white,.9,400);x-=45}
 const n=statusData.battery;
 if(n>=0&&battery!=='off'){
  if(clock)box(x+7,13,.65,10,'#777');
  round(x-21,12.6,18.3,10.4,1.4,null,'#ddd',1);
  box(x-19.3,14.4,14.9*n/100,6.8,white);round(x-2,15,2,5,1,'#eee');
  if(statusData.powered)chargeBolt(x-12,17.8);
  x-=21;
  if(battery==='text'){
   const width=n===100?27:n>=10?22:16;
   text(n+'%',x-4-width/2,18,13.4,white,.82,400);
   x-=width+5
  }
 }else x+=clock?10:4;
 if(statusData.net){
  g.save();g.translate(x-13,17);edge('M-8 -2Q0 -9 8 -2M-5 1Q0 -4 5 1M-2 4Q0 2 2 4',white,1.8);circle(0,6,1,white);g.restore();x-=21
 }
 if(statusData.bt){
  g.save();g.translate(x-10,17.6);
  edge('M-4.5 -4.5L4.1 3.7L0 7.1V-7.1L4.1 -3.7L-4.5 4.5',white,1.55);
  g.restore()
 }
}
const foldersOS=new Map(),scriptsOS=new Map(),osLabels=new Map();
const inOS=()=>foldersOS.has(page);
function systemTools(paths,flags={}){
 Object.assign(displayOS,flags);
 // Keep selections stable if a tool toggled between Enable and Disable.
 const prev=menuKeySafe();
 for(const k of foldersOS.keys())delete menusByPage[k];
 foldersOS.clear();scriptsOS.clear();osLabels.clear();
 function folder(id,parent,title){
  if(!foldersOS.has(id)){
   foldersOS.set(id,parent);osLabels.set(id,title);
   menusByPage[id]=[];positions[id]??=0;
   if(id!=='Options')menusByPage[parent].push(id)
  }
 }
 folder('Options','system','Options');
 for(const path of paths){
  const parts=path.split('/'),file=parts.pop();
  let dir='Options';
  for(const name of parts){const child=dir+'/'+name;folder(child,dir,name);dir=child}
  const k='script/'+path;
  menusByPage[dir].push(k);scriptsOS.set(k,path);osLabels.set(k,file.slice(0,-3))
 }
 for(const id of foldersOS.keys()){
  const a=menusByPage[id];
  a.sort((a,b)=>Number(foldersOS.has(b))-Number(foldersOS.has(a))||osLabels.get(a).toLowerCase().localeCompare(osLabels.get(b).toLowerCase()));
  if(!a.length)a.push('stockMenu');
  positions[id]=Math.min(positions[id],a.length-1)
 }
 if(page.startsWith('Options')&&!inOS())page='Options';
 if(inOS()&&menusByPage[page].includes(prev))positions[page]=menusByPage[page].indexOf(prev)
}
function menuKeySafe(){return menusByPage[page]?.[positions[page]]}
systemTools([]);
vocabulary('refreshGames','Обновить список игр','Refresh game list','Оновити список ігор','Spieleliste aktualisieren','Odśwież listę gier','Actualizar lista de juegos','Actualiser la liste de jeux','Atualizar lista de jogos','Obnovit seznam her')
vocabulary('scanFailed','Не удалось обновить список','Could not refresh list','Не вдалося оновити список','Aktualisierung fehlgeschlagen','Nie udało się odświeżyć','No se pudo actualizar','Échec de l’actualisation','Falha ao atualizar','Aktualizace se nezdařila')
vocabulary('scanTool','Поиск игр','Scan for games','Пошук ігор','Spiele suchen','Szukaj gier','Buscar juegos','Chercher des jeux','Buscar jogos','Vyhledat hry')
vocabulary('scummMenu','Меню ScummVM','ScummVM menu','Меню ScummVM','ScummVM-Menü','Menu ScummVM','Menú de ScummVM','Menu ScummVM','Menu do ScummVM','Nabídka ScummVM')
function systemRequest(key){
 if(page==='system'&&key==='refreshGames'){save();_host('rescan');return}
 if(page!=='apps'&&deviceTool(key))return;
 if(key==='stockMenu'){save();_host('stock');return}
 if(page==='apps'){const f=appGames[cursor()];if(f)launchNative(f);return}
 {
  const path=key==='ScreenScraper'?'START → Scraper':key==='stockMenu'?'START':'START → Options';
  modal={type:'clear',tool:'return-stock',choice:0,title:T(key),message:T('backStock'),note:path}
 }
 update()
}
function confirmSystem(){
 const {choice,tool}=modal;modal=null;
 if(choice){save();if(tool==='return-stock')_host('stock')}
 update()
}

function labelForSystem(sys){
 return systems[ids.indexOf(sys)]||baseNames[baseIDs.indexOf(sys)]||sys.toUpperCase()
}
function visiblePool(){
 const mode=prefs.visibility??(prefs.all?0:2);
 const pool=mode===2?baseIDs.filter(k=>bySystem.has(k)):[...bySystem.keys()];
 return mode===0?pool.filter(k=>!displayOS.hidden.includes(k)):pool
}
function systemsLabel(){
 const mode=prefs.visibility??(prefs.all?0:2);
 return ['dArkOS',T('all'),T('standard')][mode]+' · '+visiblePool().length
}
function cycleSystems(step){
 prefs.visibility=mod((prefs.visibility??(prefs.all?0:2))+step,3);
 const selected=ids[mod(target,ids.length)];animation=null;
 options();pos=target=Math.max(0,ids.indexOf(selected));save();update()
}

vocabulary('panelMenu backlightLCD brightnessLCD contrastLCD saturationLCD hueLCD resetLCD runToolLabel unavailableLCD',
 'Дисплей|Подсветка|Яркость изображения|Контрастность|Насыщенность|Оттенок|Сбросить цвета|Запустить|Недоступно',
 'Display|Backlight|Image brightness|Contrast|Saturation|Hue|Reset colours|Run|Unavailable',
 'Дисплей|Підсвітка|Яскравість зображення|Контрастність|Насиченість|Відтінок|Скинути кольори|Запустити|Недоступно',
 'Anzeige|Beleuchtung|Bildhelligkeit|Kontrast|Sättigung|Farbton|Farben zurücksetzen|Starten|Nicht verfügbar',
 'Ekran|Podświetlenie|Jasność obrazu|Kontrast|Nasycenie|Odcień|Resetuj kolory|Uruchom|Niedostępne',
 'Pantalla|Retroiluminación|Brillo de imagen|Contraste|Saturación|Tono|Restablecer colores|Ejecutar|No disponible',
 'Écran|Rétroéclairage|Luminosité|Contraste|Saturation|Teinte|Réinitialiser les couleurs|Exécuter|Indisponible',
 'Ecrã|Retroiluminação|Brilho da imagem|Contraste|Saturação|Matiz|Repor cores|Executar|Indisponível',
 'Displej|Podsvícení|Jas obrazu|Kontrast|Sytost|Odstín|Obnovit barvy|Spustit|Nedostupné');
function confirmCaption(m){return m.verb||(m.tool==='return-stock'?'open':m.tool?'yesIt':'confirm')}
const panelKeys=menusByPage.panelMenu.slice(0,5);
let panelData=[-1,-1,-1,-1,-1];
function readDisplay(){
 panelData=_host('panel')||[-1,-1,-1,-1,-1]
}
function setDisplay(k,n){
 const result=_host('panel',k,n);
 if(!result?.[5]||result[k]!==n){
  readDisplay();info(T(panelKeys[k]),T('unavailableLCD'));return false
 }
 panelData=result;return true
}
function adjustDisplay(key,step){
 const i=panelKeys.indexOf(key),v=panelData[i];
 if(v<0)info(T(key),T('unavailableLCD'));
 else setDisplay(i,Math.max(i===0?1:0,Math.min(100,v+step*2)));
 update()
}
function resetDisplay(){
 for(let i=1;i<=4;i++)if(panelData[i]>=0&&panelData[i]!==50&&!setDisplay(i,50))break;
 update()
}
function panelSample(idx){
 const v=panelData[idx];
 center(idx===5?T('resetLCD'):v<0?T('unavailableLCD'):v+'%',106,99,idx===5||v<0?14:22,white,166,650);
 const bars=['#f4f4f4','#ffe01a','#21e0e0','#30d454','#e31abe','#ed3333','#2247de'];
 bars.forEach((c,i)=>box(26+i*23,124,23,41,c));
 for(let i=0;i<14;i++){
  const n=Math.round(255*i/13);box(26+i*11.5,165,11.5,20,'rgb('+n+','+n+','+n+')')
 }
 if(idx<5&&v>=0){
  polygon(26,207,161,9,'#0b0b0d','#777780',.6,2);
  if(v>0)box(28,209,157*v/100,5,hot());
  if(idx)edge('M106.5 204v15',white,.8)
 }else center('50  /  50  /  50  /  50',106,211,12,muted,154,550)
}


lexicon.sound[0]='Звуки в меню';
vocabulary('audioMenu gateMode gateNormal gateSmart gateStrong gateUnit',
 'Звук|Режим|Обычный|Умный|Агрессивный|мс',
 'Sound|Mode|Normal|Smart|Aggressive|ms',
 'Звук|Режим|Звичайний|Розумний|Агресивний|мс',
 'Ton|Modus|Normal|Intelligent|Aggressiv|ms',
 'Dźwięk|Tryb|Normalny|Inteligentny|Agresywny|ms',
 'Sonido|Modo|Normal|Inteligente|Agresivo|ms',
 'Son|Mode|Normal|Intelligent|Agressif|ms',
 'Som|Modo|Normal|Inteligente|Agressivo|ms',
 'Zvuk|Režim|Běžný|Chytrý|Agresivní|ms')
const gateModes=['gateNormal','gateSmart','gateStrong'];
vocabulary('quietOutput',
 'Тихий общий звук','Quiet audio','Тихий звук','Leiser Ton','Cichy dźwięk',
 'Volumen reducido','Son réduit','Som reduzido','Tlumený zvuk')
vocabulary('wakeKeys wakeScope',
 'Будить кнопками|В играх',
 'Wake on button|In games',
 'Будити кнопками|В іграх',
 'Per Taste wecken|In Spielen',
 'Budź przyciskiem|W grach',
 'Activar con botón|En juegos',
 'Réveil par bouton|En jeu',
 'Ativar por botão|Nos jogos',
 'Budit tlačítkem|Ve hrách')
vocabulary('noiseGate levelHint lowHint highHint',
 'Шумоподавление|Чем выше, тем тише паузы.|0 — выключено|Тихие звуки могут пропасть.',
 'Noise gate|Higher levels quiet more gaps.|0 means off|Soft sounds may be lost.',
 'Шумозаглушення|Вищий рівень — тихіші паузи.|0 — вимкнено|Тихі звуки можуть зникнути.',
 'Rauschsperre|Höher für ruhigere Pausen.|0 ist aus|Leise Töne können fehlen.',
 'Bramka szumów|Wyżej = ciszej w przerwach.|0 — wyłączona|Ciche dźwięki mogą zniknąć.',
 'Puerta de ruido|Más nivel, pausas más suaves.|0 desactiva el filtro|Se pueden perder sonidos leves.',
 'Porte de bruit|Plus haut, pauses plus calmes.|0 désactive le filtre|Les sons faibles peuvent se perdre.',
 'Porta de ruído|Mais alto, pausas mais calmas.|0 desativa o filtro|Sons suaves podem desaparecer.',
 'Šumová brána|Vyšší stupeň ztiší více pauz.|0 znamená vypnuto|Tiché zvuky mohou zmizet.')
// Strength 1 admits a single nonzero S16 sample in every mode. Keep
// the old enabled flag and dB field in the profile for migration.
const gateLevels=[null,-105,-90,-84,-80,-78,-75,-72,-69,-66,-60];
function strengthFromProfile(){
 if(prefs.noiseGate!==true)return 0;
 const db=Number.isFinite(prefs.quietLevel)?prefs.quietLevel:-72;
 if(db< -90)return 1;
 let best=2;
 for(let i=3;i<gateLevels.length;i++)
  if(Math.abs(db-gateLevels[i])<Math.abs(db-gateLevels[best]))best=i;
 return best
}
function applyGate(){
 if(!Number.isInteger(prefs.strength)||prefs.strength<0||prefs.strength>10)prefs.strength=strengthFromProfile();
 prefs.noiseGate=prefs.strength>0;
 prefs.quietLevel=gateLevels[prefs.strength]??-90;
 prefs.wakeKeys=prefs.wakeKeys!==false;
 prefs.quietOutput=prefs.quietOutput===true;
 if(![0,1,2].includes(prefs.gateMode))prefs.gateMode=0;
 _host('gate',prefs.noiseGate,prefs.quietLevel,prefs.wakeKeys,prefs.quietOutput,prefs.gateMode)
}
function audioRows(){
 const values={noiseGate:prefs.strength?prefs.strength+' / 10':'0 · '+T('off'),gateMode:T(gateModes[prefs.gateMode]),
  wakeKeys:T(prefs.wakeKeys?'on':'off'),quietOutput:prefs.quietOutput,sound:T(prefs.sound?'on':'off')};
 return menusByPage.audioMenu.map(key=>[T(key),values[key]])
}
function assignAudio(values){
 const [strength,mode,wake,sound]=values;
 prefs.strength=strength;prefs.gateMode=mode;prefs.wakeKeys=!!wake;prefs.sound=!!sound;
 applyGate()
}
function importAudio(launcher){
 let values;
 try{values=JSON.parse(_host('readHudAudio')||'null')}catch{}
 if(Array.isArray(values)&&values.length===6){
  assignAudio(values);prefs.lamps.level=values[5]?1:0;
  if(launcher)save()
 }else applyGate()
}
function changeGate(key,step,inGame=false){
 if(key==='gateMode')prefs.gateMode=mod(prefs.gateMode+step,3);
 else if(key==='noiseGate')prefs.strength=Math.max(0,Math.min(10,prefs.strength+step));
 else if(['wakeKeys','quietOutput','sound'].includes(key))prefs[key]=!prefs[key];
 else return;
 if(inGame){applyGate();return}
 if(key==='sound')sound(true);else applyGate();
 save();update()
}
function gateMeter(){
 const n=prefs.strength;
 center(T('noiseGate'),106,92,12.4,white,172,600);
 center(n+'',106,124,32,n?hot():muted,120,670);
 for(let i=0;i<10;i++){
  const h=12+2.7*i,x=32+i*15,v=i<n;
  polygon(x,182-h,12,h,v?vert(143,183,[[0,white],[.23,hot()],[1,tint(.68)]]):'#ffffff12',v?hot():'#64646a',.65,2)
 }
 edge('M32 188H179','#ffffff35',.6);
 center(T('levelHint'),106,207,10.6,white,172,520);
 center(T(n?'highHint':'lowHint'),106,226,10.3,n?muted:hot(),172,500)
}
function gateIcon(x,y){
 const k=menuKey(),mode=prefs.gateMode;
 const hold=['2200','300 – 1000','180 – 500'][mode]+' '+T('gateUnit');
 const header={wakeKeys:T('wakeScope'),quietOutput:prefs.quietOutput?'−75%':'0%',gateMode:prefs.noiseGate?hold:T('off')};
 if(header[k])center(header[k],x,83,10.6,hot(),165,570);
 const bars=[4,8,17,10,23,14,6,12,8,3,7];
 const scale=k==='quietOutput'&&prefs.quietOutput ? .25 : 1;
 bars.forEach((v,i)=>edge('M'+(x+(i-5)*5)+' '+(y-v*scale)+'v'+2*v*scale,hot(),2.6))
}

vocabulary('ledPower ledEffect ledTheme ledNormal ledBreath ledCycle ledScroll ledPulse ledReady ledRainbow',
 'Подсветка|Режим|В цвет обводки|Статичный|Дыхание|Перелив|Волна|Пульс|Оба стика|Радуга',
 'Lighting|Effect|Match outline|Solid|Breathe|Cycle|Wave|Pulse|Both sticks|Rainbow',
 'Підсвітка|Ефект|Колір контуру|Статичний|Дихання|Перелив|Хвиля|Пульс|Обидва стіки|Веселка',
 'Beleuchtung|Effekt|Konturfarbe|Statisch|Atmen|Wechsel|Welle|Puls|Beide Sticks|Regenbogen',
 'Podświetlenie|Efekt|Kolor konturu|Stały|Oddech|Cykl|Fala|Puls|Oba drążki|Tęcza',
 'Iluminación|Efecto|Color del contorno|Fijo|Respirar|Ciclo|Onda|Pulso|Ambos sticks|Arcoíris',
 'Éclairage|Effet|Couleur du contour|Fixe|Respiration|Cycle|Onde|Pulsation|Deux sticks|Arc-en-ciel',
 'Iluminação|Efeito|Cor do contorno|Fixo|Respirar|Ciclo|Onda|Pulso|Ambos os sticks|Arco-íris',
 'Podsvícení|Efekt|Barva obrysu|Stálý|Dýchání|Cyklus|Vlna|Pulz|Obě páčky|Duha');
vocabulary('ledHue cRed cGreen cBlue cYellow cCyan cPink',
 'Цвет|Красный|Зелёный|Синий|Жёлтый|Голубой|Пурпурный',
 'Colour|Red|Green|Blue|Yellow|Cyan|Magenta',
 'Колір|Червоний|Зелений|Синій|Жовтий|Блакитний|Пурпурний',
 'Farbe|Rot|Grün|Blau|Gelb|Cyan|Magenta',
 'Kolor|Czerwony|Zielony|Niebieski|Żółty|Błękitny|Purpurowy',
 'Color|Rojo|Verde|Azul|Amarillo|Cian|Magenta',
 'Couleur|Rouge|Vert|Bleu|Jaune|Cyan|Magenta',
 'Cor|Vermelho|Verde|Azul|Amarelo|Ciano|Magenta',
 'Barva|Červená|Zelená|Modrá|Žlutá|Azurová|Purpurová');
const ledIds=[3,1,2,5,4,6],ledNames=['cRed','cGreen','cBlue','cYellow','cCyan','cPink'];
const ledSwatches=['#ff4545','#46ff76','#4d91ff','#fff34d','#31fbff','#f657ff'];
vocabulary('ledBeat ledFlash ledBeacon ledFade ledDemo',
 'Сердцебиение|Импульс|Маяк|Затухание|Просмотр',
 'Heartbeat|Flash|Beacon|Fade|Preview',
 'Серцебиття|Імпульс|Маяк|Згасання|Перегляд',
 'Herzschlag|Impuls|Leuchtfeuer|Ausblenden|Vorschau',
 'Bicie serca|Impuls|Latarnia|Wygasanie|Podgląd',
 'Latido|Destello|Faro|Desvanecer|Vista previa',
 'Battement|Impulsion|Phare|Fondu|Aperçu',
 'Batimento|Impulso|Farol|Desvanecer|Prévia',
 'Tep|Impulz|Maják|Zhasínání|Náhled');
const ledEffects=['ledNormal','ledBreath','ledRainbow','ledScroll','ledPulse','ledCycle','ledBeat','ledFlash','ledBeacon','ledFade'];
const singleEffects=[0,1,4,6,7,8,9],multiEffects=[2,3,5];
const allEffects=[...singleEffects,...multiEffects];
const multiLed=e=>multiEffects.includes(e);
let ledDemo=false,ledTime=0,ledRefresh=0;
// Map the actual accent (including auto), independent of skin brightness.
// MCU order: 1 green, 2 blue, 3 red, 4 cyan, 5 yellow, 6 red+blue.
const accentLED=[
 3,3,5,5, 1,1,1,4, 4,4,2,2, 6,6,6,6, 3,3,5,2,
 3,3,5,5, 5,1,1,1, 4,4,2,2, 6,6,6,3, 3,5,4,4
];
function initLights(){
 const current=_host('lightsRead');
 if(!prefs.lamps||typeof prefs.lamps!=='object'||Array.isArray(prefs.lamps)){
  let [level,mode]=current||[0,3];
  prefs.lamps={level,hue:Math.max(0,ledIds.indexOf(mode%16)),effect:({7:2,8:3,23:4,24:5})[mode]??(mode>16?1:0),follow:0}
 }
 const l=prefs.lamps;
 // Older profiles used 1..5 for enabled rings.
 l.level=l.level>0?1:0;
 if(!Number.isInteger(l.hue)||l.hue<0||l.hue>=ledIds.length)l.hue=0;
 if(!allEffects.includes(l.effect))l.effect=0;
 l.follow=l.follow===1||l.follow===true?1:0;
 if(l.follow&&multiLed(l.effect))l.effect=1;
}
function lampColor(){
 const l=prefs.lamps;
 return l.follow?(accentLED[accents.indexOf(colors)]??ledIds[l.hue]):ledIds[l.hue]
}
// Duration and an actual MCU mode. Changing brightness alone did not
// produce a visible fade on the RG52 Mini. Mode 7 was steady white.
const spectrumLED=[3,5,1,4,2,6];
function lampSteps(effect,c){
 switch(effect){
  case 2:return spectrumLED.map(id=>[570,id]);
  // Pulse: one breathing phase, then a short steady peak in the same hue.
  // Mode 23 is white breathing, not a colour-independent pulse.
  case 4:return [[2100,c+16],[650,c]];
  case 6:return [[240,c],[240,9],[290,c],[980,9]];
  case 7:return [[520,c],[520,9]];
  case 8:return [[320,c],[1550,9]];
  case 9:return [[3150,c+16],[1050,9]];
  default:return []
 }
}
function lampProgram(){
 const e=prefs.lamps.effect,c=lampColor(),steps=lampSteps(e,c);
 return {mode:steps.length?steps[0][1]:({0:c,1:c+16,3:8,5:24})[e],steps}
}
function lampPhase(time){
 const {mode,steps}=lampProgram();
 if(steps.length){
  let t=mod(time,steps.reduce((a,b)=>a+b[0],0));
  for(const [ms,v] of steps){if(t<ms)return [v,t];t-=ms}
 }
 return [mode,time]
}
function applyLights(preview=false){
 const l=prefs.lamps;
 if(!l)return;
 const {mode,steps}=lampProgram();
 _host('lights',ledDemo?1:l.level,mode,preview,...steps.flat())
}
function ledRows(){
 const l=prefs.lamps;
 return menusByPage.led.map((k,i)=>[T(k),[T(l.level?'on':'off'),T(ledEffects[l.effect]),multiLed(l.effect)?T('ledRainbow'):T(ledNames[ledIds.indexOf(lampColor())]),l.follow===1][i]])
}
function changeLED(k,d){
 const l=prefs.lamps;
 if(k==='ledPower')l.level=l.level?0:1;
 else if(k==='ledEffect'){
  const list=l.follow?singleEffects:allEffects;
  l.effect=list[mod(list.indexOf(l.effect)+d,list.length)]
 }else if(k==='ledHue'){
  l.hue=mod(ledIds.indexOf(lampColor())+d,6);l.follow=0;
  if(multiLed(l.effect))l.effect=l.effect===5?1:0
 }else{
  l.follow=l.follow?0:1;
  if(l.follow&&multiLed(l.effect))l.effect=l.effect===5?1:0
 }
 ledDemo=!l.level&&k!=='ledPower';ledTime=now;ledRefresh=now+95;
 save();applyLights(true);update()
}
function lampPreview(){
 const l=prefs.lamps,t=now-ledTime,lit=ledDemo||l.level;
 center(T(ledDemo?'ledDemo':'ledReady'),106,96,13,white,166,610);
 const [mode,elapsed]=lampPhase(t);
 const c=ledSwatches[ledIds.indexOf(mode%16)]||'#f5f5ff';
 const hue=i=>mode===8||mode===24?ledSwatches[mod(Math.floor((i+t/65)/6),6)]:c;
 const power=!lit||mode===9?0:(mode>=17 ? .5+.5*Math.cos(elapsed*Math.PI/1050):1);
 for(const x of [68,145]){
  const y=x===68?138:171;
  if(power){
   const glow=stops(g.createRadialGradient(x,y,0,x,y,38),[[0,hue(0)],[1,hue(0)+'00']]);
   g.save();g.globalAlpha=power*.7;box(x-38,y-38,76,76,glow);g.restore()
  }
  circle(x,y,28,'#0a0a0d',skin[1],2);
  for(let i=0;i<36;i++){
   const a=i*Math.PI/18;circle(x+23*Math.cos(a),y+23*Math.sin(a),2.2,power?hue(i)+Math.round(68+187*power).toString(16):'#404047')
  }
  circle(x,y,19,vert(y-20,y+20,[[0,'#61616a'],[.4,'#24242a'],[1,'#0b0b0e']]),'#07080b',1.8);
  circle(x,y,14,'#17171b','#303037',1)
 }
}

lexicon.shutdown[0]='Выключение консоли';
vocabulary('toHome doQuit',
 'Выйти в главное меню|Выйти',
 'Exit to main menu|Exit',
 'Вийти в головне меню|Вийти',
 'Zum Hauptmenü|Verlassen',
 'Wyjdź do menu głównego|Wyjdź',
 'Salir al menú principal|Salir',
 'Retour au menu principal|Quitter',
 'Sair para o menu principal|Sair',
 'Zpět do hlavní nabídky|Ukončit');
vocabulary('quickTitle undoQuick',
 'Быстрое меню|Вернуть как было',
 'Quick menu|Undo changes',
 'Швидке меню|Повернути як було',
 'Schnellmenü|Änderungen rückgängig',
 'Szybkie menu|Cofnij zmiany',
 'Menú rápido|Deshacer cambios',
 'Menu rapide|Annuler les changements',
 'Menu rápido|Desfazer alterações',
 'Rychlá nabídka|Vrátit změny')
vocabulary('cpuTemp cpuFreq',
 'Температура чипа|Частота CPU','Chip temperature|CPU frequency','Температура чипа|Частота CPU',
 'Chiptemperatur|CPU-Takt','Temperatura układu|Zegar CPU','Temperatura del chip|Frecuencia CPU',
 'Température du SoC|Fréquence CPU','Temperatura do chip|Frequência CPU','Teplota čipu|Frekvence CPU')
vocabulary('ramHUD','Оперативная память','RAM usage','Оперативна пам’ять','RAM-Belegung','Użycie RAM','Uso de RAM','Mémoire vive','Uso de RAM','Využití RAM')
const quickParts=menusByPage.quickTitle;
const quickRoot=[];
function quickVisible(k){
 const flag=prefs.quick?.[k];
 if(typeof flag==='boolean')return flag;
 if(k==='clockHUD')return visibleStatus()[0];
 if(k==='batteryHUD')return visibleStatus()[1]!=='off';
 return true
}
function toggleQuick(k){
 if(!quickParts.includes(k))return;
 prefs.quick={...prefs.quick,[k]:!quickVisible(k)};save();update()
}
function quickSection(k){return k==='audioMenu'||k==='panelMenu'}
const quickAudio=menusByPage.audioMenu.filter(k=>k!=='quietOutput');
let quickRow=0,quickConfirm=0,quickError=false,quickPage='',quickBefore=null;
function hudStart(){
 ratio=3;configurePalette();initLights();
 if(prefs.hudOS){displayOS.clock=prefs.hudOS.clock;displayOS.battery=prefs.hudOS.battery}
 importAudio(false);applyLights()
}
const quickKeys=()=>quickPage==='panelMenu'?[...menusByPage.panelMenu,'undoQuick']:
 quickPage==='audioMenu'?[...quickAudio,'undoQuick']:quickRoot;
const audioState=()=>[prefs.strength,prefs.gateMode,+prefs.wakeKeys,+prefs.sound,prefs.quietLevel];
function publishQuick(previous){
 if(_host('saveHudAudio',JSON.stringify([...audioState(),+prefs.lamps.level]))===false){
  assignAudio(previous);quickError=true
 }
}
function undoSection(){
 if(quickPage==='panelMenu'){
  readDisplay();
  for(let i=0;i<5;i++){
   const target=quickBefore.panel[i];
   if(target>=0&&target!==panelData[i]&&!setDisplay(i,target))quickError=true
  }
  modal=null
 }else{
  const prev=audioState();assignAudio(quickBefore.audio);publishQuick(prev)
 }
}
function quickInput(key){
 if(hudPowerKey(key))return;
 if(key==='open'){
  quickRoot.splice(0,quickRoot.length,...quickParts.slice(0,3).filter(quickVisible),'toHome');
  quickPage='';quickRow=quickConfirm=0;quickError=false;readDisplay();
  quickBefore={panel:panelData.slice(0,5),audio:audioState()};return
 }
 const keys=quickKeys(),k=keys[quickRow];
 quickError=false;
 if(key==='B'){
  if(quickConfirm){quickConfirm=0;return}
  if(quickPage){quickRow=quickRoot.indexOf(quickPage);quickPage='';return}
  _host('close');return
 }
 if(quickConfirm){
  if(key==='LEFT'||key==='RIGHT')quickConfirm=3-quickConfirm;
  if(key==='A'){
   const run=quickConfirm===2;
   quickConfirm=0;if(run&&k==='toHome')_host('home')
  }
  return
 }
 if(key==='UP'||key==='DOWN'){
  quickRow=mod(quickRow+(key==='DOWN'?1:-1),keys.length);return
 }
 if(!quickPage){
  if(key==='A'&&quickSection(k)){
   quickPage=k;quickRow=0;if(k==='panelMenu')readDisplay()
  }else if(k==='led'){
   if(key==='A'||key==='LEFT'||key==='RIGHT'){
    const old=prefs.lamps.level;prefs.lamps.level=1-old;
    publishQuick(audioState());
    if(quickError)prefs.lamps.level=old;else applyLights()
   }
  }else if(key==='A'&&k==='toHome')quickConfirm=1;
  return
 }
 if(k==='undoQuick'){if(key==='A')undoSection();return}
 if(quickPage==='audioMenu'){
  if(key==='A'||key==='LEFT'||key==='RIGHT'){
   const prev=audioState();changeGate(k,key==='LEFT'?-1:1,true);
   if(JSON.stringify(prev)!==JSON.stringify(audioState()))publishQuick(prev)
  }
  return
 }
 modal=null;
 if(k==='resetLCD'){if(key==='A')resetDisplay()}
 else if(key==='LEFT'||key==='RIGHT')adjustDisplay(k,key==='LEFT'?-1:1);
 quickError=!!modal;modal=null
}
function quickSymbol(k,y,color){
 g.save();g.translate(39,y);
 const d={panelMenu:'M-8 -6H8V4H-8ZM0 4V7M-5 7H5',
  audioMenu:'M-8 -2V2M-4 -5V5M0 -8V8M4 -4V4M8 -2V2',
  led:'M-8 0A8 8 0 1 0 8 0A8 8 0 1 0 -8 0M-4 0A4 4 0 1 0 4 0A4 4 0 1 0 -4 0',
  toHome:'M-9 0L0 -8L9 0M-6 -2V7H-2V2H2V7H6V-2'};
 edge(d[k],color,1.45);g.restore()
}
function quickStatus(){
 const clock=quickVisible('clockHUD'),style=!quickVisible('batteryHUD')?'off':prefs.quick?.batteryHUD===true?'text':visibleStatus()[1];
 const temp=quickVisible('cpuTemp'),freq=quickVisible('cpuFreq');
 const data=(temp||freq)?_host('hudCPU'):null;
 const t=temp&&data?.[0]>=0?data[0]+'°C':'';
 const f=freq&&data?.[1]>0?(data[1]/1000000).toFixed(2)+' GHz':'';
 const ram=quickVisible('ramHUD'),used=ram?_host('hudMemory'):null;
 const title=T(quickPage||'quickTitle');
 const twoRows=t||f||ram;
 if(twoRows){
  write(title,26,43,12.5,hot(),108,'left',660);
  let x=26;
  g.save();g.textAlign='left';g.textBaseline='middle';
  function metric(text,weight,color=white){
   g.font=weight+' 10.4px Tektur,Arial,sans-serif';
   g.fillStyle=color;
   g.fillText(text,x,56,64);
   x+=Math.min(64,g.measureText(text).width)+11
  }
  if(t)metric(t,520);
  if(f)metric(f,560,data[2]?'#ff4949':white);
  if(ram){
   const n=Number.isInteger(used)&&used>=0?(used/1048576).toFixed(1):'—';
   metric('RAM '+(prefs.lang===1?n:n.replace('.',',')),550)
  }
  g.restore()
 }else write(title,26,51,13.2,hot(),109,'left',660);
 let x=242;
 const y=twoRows?43:51;
 if(clock){right(timeNow(),x,y,12.5,white,40,570);x-=45}
 if(style==='off')return;
 const n=_host('hudBattery');
 if(!Number.isInteger(n)||n<0||n>100)return;
 round(x-20,y-5,17,10,1.4,null,white,1);
 if(n>0)box(x-18.5,y-3.5,14*n/100,7,n<15?'#ff7855':hot());
 round(x-2,y-2,1.5,4,0.6,white);
 if(_host('hudPowered'))chargeBolt(x-11.5,y);
 if(style==='text')right(n+'%',x-23,y,11.8,white,35,550)
}
function quickDraw(){
 g=screenContext;g.setTransform(1280/W,0,0,720/H,0,0);
 if(hudPower){drawHudPower();return}
 const x=12,keys=quickKeys();
 polygon(x,28,246,242,vert(28,270,[[0,skin[2]],[.16,skin[3]],[1,'#0a0a0d']]),skin[1],1.2,12);
 edge('M14 41L25 30H217',hot(),1.3);flare(76,30,44,5);

 quickStatus();
 edge('M24 64H246',steel,.7);
 if(quickConfirm){
  navIcon(0,135,110,2.4,hot());
  center(T('toHome')+'?',135,158,16,white,202,600);
  for(let i=0;i<2;i++){
   const left=24+114*i;
   if(quickConfirm===1+i)highlight(left,191,107,28);
   center(T(i?'doQuit':'cancel'),left+53,205,11.8,white,99,590)
  }
 }else{
  const rh=Math.min(40,168/keys.length);
  const values=quickPage==='audioMenu'?Object.fromEntries(menusByPage.audioMenu.map((k,i)=>[k,audioRows()[i][1]])):{};
  keys.forEach((k,i)=>{
   const y=68+(168-keys.length*rh)/2+i*rh,cy=y+rh/2-1,active=quickRow===i;
   if(active)highlight(20,y,230,rh-2.2);
   else if(i+1<keys.length)edge('M27 '+(y+rh-1)+'H243','#ffffff25',.55);
   const accent=active?hot():muted;
   if(!quickPage){
    quickSymbol(k,cy,accent);
    write(T(k),57,cy,12.1,active?white:'#dadadd',k==='led'?119:173,'left',active?630:490);
    if(k==='led')right('‹ '+T(prefs.lamps.level?'on':'off')+' ›',241,cy,11,accent,59,580);
    if(quickSection(k))edge('M235 '+(cy-4)+'l4 4 -4 4',accent,1.3);
    return
   }
   const val=quickPage==='audioMenu'?values[k]:i<5?(panelData[i]<0?'—':panelData[i]+'%'):null;
   const width=quickPage==='audioMenu'?78:55;
   write(T(k),29,cy,11.3,active?white:'#dadadd',val==null?207:204-width,'left',active?630:490);
   if(val!=null)right('‹ '+val+' ›',241,cy,11,accent,width,580)
  });
 }
 edge('M24 240H246',steel,.6);
 if(quickError)center(T('unavailableLCD'),135,254,12,hot(),195);
 else {badge(34,254,'B');write(T('back'),48,254,11,white,81);
  if(quickConfirm||!quickPage||['resetLCD','undoQuick'].includes(keys[quickRow])){
   badge(146,254,'A');write(T('choose'),160,254,11,white,84)
  }else right('‹  /  ›',241,254,12.2,hot(),88,600)}
}
function quickMeter(kind,n){
 g=screenContext;g.setTransform(1280/W,0,0,720/H,0,0);
 const a=meterPlate(kind,n),fill=meterFill();
 g.drawImage(a,152,13,224,40);
 if(n>0){g.save();g.rect(195,26,125*n/100,12);g.clip();g.drawImage(fill,195,26,125,12);g.restore()}
}

// UI strings only. Keep SSIDs, device names, paths and other user data verbatim.
const systemCopy=`
enableIt|Включить|Enable|Увімкнути|Aktivieren|Włącz|Activar|Activer|Ativar|Zapnout
disableIt|Отключить|Disable|Вимкнути|Deaktivieren|Wyłącz|Desactivar|Désactiver|Desativar|Vypnout
connectIt|Подключить|Connect|Підключити|Verbinden|Połącz|Conectar|Connecter|Conectar|Připojit
disconnectIt|Отключить|Disconnect|Від’єднати|Trennen|Rozłącz|Desconectar|Déconnecter|Desconectar|Odpojit
pairIt|Создать пару|Pair|Створити пару|Koppeln|Sparuj|Emparejar|Associer|Emparelhar|Spárovat
trustIt|Создать пару и доверять устройству?|Pair and trust this device?|Спарувати й довіряти пристрою?|Koppeln und dem Gerät vertrauen?|Sparować i zaufać urządzeniu?|¿Emparejar y confiar en el dispositivo?|Associer et approuver cet appareil ?|Emparelhar e confiar no dispositivo?|Spárovat a důvěřovat zařízení?
forgetIt|Забыть|Forget|Забути|Entfernen|Zapomnij|Olvidar|Oublier|Esquecer|Zapomenout
forgetBt|Удалить сопряжение|Remove pairing|Видалити пару|Kopplung löschen|Usuń parowanie|Eliminar vínculo|Dissocier|Remover vínculo|Zrušit párování
forgetWifi|Забыть сеть|Forget network|Забути мережу|Netzwerk entfernen|Zapomnij sieć|Olvidar red|Oublier le réseau|Esquecer rede|Zapomenout síť
deleteIt|Удалить|Delete|Видалити|Löschen|Usuń|Eliminar|Supprimer|Excluir|Smazat
createIt|Создать|Create|Створити|Erstellen|Utwórz|Crear|Créer|Criar|Vytvořit
resetIt|Сбросить|Reset|Скинути|Zurücksetzen|Resetuj|Restablecer|Réinitialiser|Redefinir|Obnovit
restoreIt|Восстановить|Restore|Відновити|Wiederherstellen|Przywróć|Restaurar|Restaurer|Restaurar|Obnovit
installIt|Установить|Install|Встановити|Installieren|Instaluj|Instalar|Installer|Instalar|Nainstalovat
rollbackIt|Откатить|Roll back|Відкотити|Zurücksetzen|Cofnij|Revertir|Restaurer|Reverter|Vrátit
changeIt|Изменить|Change|Змінити|Ändern|Zmień|Cambiar|Modifier|Alterar|Změnit
yesIt|Подтвердить|Confirm|Підтвердити|Bestätigen|Potwierdź|Confirmar|Confirmer|Confirmar|Potvrdit
matching|Код совпадает?|Does the code match?|Код збігається?|Stimmt der Code überein?|Czy kod się zgadza?|¿Coincide el código?|Le code correspond-il ?|O código confere?|Souhlasí kód?
serviceMenu|Продвинутые настройки|Advanced settings|Розширені налаштування|Erweiterte Einstellungen|Ustawienia zaawansowane|Ajustes avanzados|Réglages avancés|Opções avançadas|Pokročilá nastavení
waitingOS|Подожди…|Please wait…|Зачекай…|Bitte warten…|Poczekaj…|Espera…|Patientez…|Aguarde…|Čekejte…
scanningOS|Идёт поиск…|Searching…|Пошук…|Suche läuft…|Wyszukiwanie…|Buscando…|Recherche…|Procurando…|Hledání…
stoppedOS|Операция прервана|Operation interrupted|Операцію перервано|Vorgang unterbrochen|Operacja przerwana|Operación interrumpida|Opération interrompue|Operação interrompida|Operace přerušena
okOS|Готово|Done|Готово|Fertig|Gotowe|Listo|Terminé|Concluído|Hotovo
failedOS|Не удалось выполнить|Action failed|Не вдалося виконати|Aktion fehlgeschlagen|Operacja nieudana|Error al ejecutar|Échec de l’opération|Falha na operação|Operace se nezdařila
noItems|Ничего не найдено|Nothing found|Нічого не знайдено|Keine Treffer|Nic nie znaleziono|Sin resultados|Aucun résultat|Nada encontrado|Nic nenalezeno
knownWifi|Сохранённые сети|Saved networks|Збережені мережі|Gespeicherte Netze|Zapisane sieci|Redes guardadas|Réseaux enregistrés|Redes salvas|Uložené sítě
scanWifi|Поиск сетей|Scan for networks|Пошук мереж|Netze suchen|Szukaj sieci|Buscar redes|Rechercher des réseaux|Buscar redes|Hledat sítě
netInfo|Сведения о сети|Network info|Інформація про мережу|Netzwerkinfo|Informacje o sieci|Información de red|Infos réseau|Informações de rede|Informace o síti
myBt|Мои устройства|My devices|Мої пристрої|Meine Geräte|Moje urządzenia|Mis dispositivos|Mes appareils|Meus dispositivos|Moje zařízení
scanBt|Поиск устройств|Scan for devices|Пошук пристроїв|Geräte suchen|Szukaj urządzeń|Buscar dispositivos|Rechercher des appareils|Buscar dispositivos|Hledat zařízení
linked|Подключено|Connected|Підключено|Verbunden|Połączono|Conectado|Connecté|Conectado|Připojeno
paired|Сопряжено|Paired|Спарено|Gekoppelt|Sparowano|Emparejado|Associé|Emparelhado|Spárováno
addr|Адрес|Address|Адреса|Adresse|Adres|Dirección|Adresse|Endereço|Adresa
passWifi|Пароль Wi-Fi|Wi-Fi password|Пароль Wi-Fi|WLAN-Passwort|Hasło Wi-Fi|Contraseña Wi-Fi|Mot de passe Wi-Fi|Senha do Wi-Fi|Heslo Wi-Fi
passOld|Текущий пароль ark|Current ark password|Поточний пароль ark|Aktuelles ark-Passwort|Bieżące hasło ark|Contraseña actual de ark|Mot de passe ark actuel|Senha atual de ark|Aktuální heslo ark
passNew|Новый пароль ark|New ark password|Новий пароль ark|Neues ark-Passwort|Nowe hasło ark|Nueva contraseña de ark|Nouveau mot de passe ark|Nova senha de ark|Nové heslo ark
passAgain|Повтори новый пароль|Repeat new password|Повтори новий пароль|Neues Passwort wiederholen|Powtórz nowe hasło|Repite la contraseña|Répétez le mot de passe|Repita a nova senha|Zopakujte nové heslo
passChange|Сменить пароль|Change password|Змінити пароль|Passwort ändern|Zmień hasło|Cambiar contraseña|Changer le mot de passe|Alterar senha|Změnit heslo
sysInfo|Сведения о системе|System info|Відомості про систему|Systeminfo|Informacje o systemie|Información del sistema|Infos système|Informações do sistema|Informace o systému
consoleOS|Консоль|Console|Консоль|Konsole|Konsola|Consola|Console|Console|Konzole
freeOS|свободно|free|вільно|frei|wolne|libre|libre|livre|volné
checkOS|Проверить обновления|Check for updates|Перевірити оновлення|Updates suchen|Sprawdź aktualizacje|Buscar actualizaciones|Vérifier les mises à jour|Verificar atualizações|Vyhledat aktualizace
undoOS|Откат обновления|Roll back update|Відкотити оновлення|Update zurücknehmen|Cofnij aktualizację|Revertir actualización|Annuler la mise à jour|Reverter atualização|Vrátit aktualizaci
advancedOS|Дополнительно|More options|Додатково|Weitere Optionen|Więcej opcji|Más opciones|Autres options|Mais opções|Další možnosti
toolsOS|Утилиты|Utilities|Утиліти|Werkzeuge|Narzędzia|Utilidades|Utilitaires|Utilitários|Nástroje
remoteOS|Удалённый доступ|Remote access|Віддалений доступ|Fernzugriff|Dostęp zdalny|Acceso remoto|Accès distant|Acesso remoto|Vzdálený přístup
usbOS|USB-накопитель|USB drive|USB-накопичувач|USB-Laufwerk|Dysk USB|Unidad USB|Stockage USB|Unidade USB|Disk USB
fanOS|Вентилятор|Fan|Вентилятор|Lüfter|Wentylator|Ventilador|Ventilateur|Ventoinha|Ventilátor
biosOS|Проверка BIOS|BIOS check|Перевірка BIOS|BIOS-Prüfung|Kontrola BIOS|Verificar BIOS|Vérification BIOS|Verificar BIOS|Kontrola BIOS
audioFix|Восстановить аудиовыход|Restore audio output|Відновити аудіовихід|Audioausgang wiederherstellen|Przywróć wyjście audio|Restaurar salida de audio|Rétablir la sortie audio|Restaurar saída de áudio|Obnovit zvukový výstup
hotkeyFix|Восстановить горячие клавиши|Restore hotkeys|Відновити гарячі клавіші|Tastenkürzel wiederherstellen|Przywróć skróty|Restaurar atajos|Rétablir les raccourcis|Restaurar atalhos|Obnovit zkratky
stockOnly|Требуется штатный режим|Use the stock menu|Потрібне штатне меню|Standardmenü verwenden|Użyj menu systemu|Usa el menú original|Utilisez le menu d’origine|Use o menu original|Použijte původní nabídku
fanWarn|Охлаждение будет отключено|Cooling will stop|Охолодження вимкнеться|Kühlung wird ausgeschaltet|Chłodzenie zostanie wyłączone|Se apagará la refrigeración|Le refroidissement sera coupé|O resfriamento será desligado|Chlazení se vypne
sysFiles|Файлы|Files|Файли|Dateien|Pliki|Archivos|Fichiers|Arquivos|Soubory
emptyOS|Пусто|Empty|Порожньо|Leer|Pusto|Vacío|Vide|Vazio|Prázdné
noNetSec|Тип защиты сети не поддерживается|Unsupported Wi-Fi security|Захист мережі не підтримується|WLAN-Schutz nicht unterstützt|Nieobsługiwane zabezpieczenia|Seguridad de red no compatible|Sécurité Wi-Fi non prise en charge|Segurança não suportada|Nepodporované zabezpečení sítě
checkSignal|Проверь пароль и сигнал|Check password and signal|Перевір пароль і сигнал|Passwort und Signal prüfen|Sprawdź hasło i sygnał|Revisa la clave y la señal|Vérifiez le mot de passe et le signal|Confira a senha e o sinal|Zkontrolujte heslo a signál
noAdapter|Адаптер недоступен|Adapter unavailable|Адаптер недоступний|Adapter nicht verfügbar|Adapter niedostępny|Adaptador no disponible|Adaptateur indisponible|Adaptador indisponível|Adaptér nedostupný
noPair|Сопряжение не выполнено|Pairing failed|Не вдалося створити пару|Kopplung fehlgeschlagen|Nie udało się sparować|Error de emparejamiento|Échec de l’association|Falha no emparelhamento|Párování selhalo
pairedOnly|Пара создана. Подключи в «Мои устройства»|Paired. Connect in My devices|Пару створено. Далі — Мої пристрої|Gekoppelt. Über Meine Geräte verbinden|Sparowano. Połącz w Moje urządzenia|Vinculado. Ve a Mis dispositivos|Associé. Voir Mes appareils|Pareado. Veja Meus dispositivos|Spárováno. Připojte v Moje zařízení
mustRestart|Перезагрузи консоль|Restart the console|Перезапусти консоль|Konsole neu starten|Uruchom konsolę ponownie|Reinicia la consola|Redémarrez la console|Reinicie o console|Restartujte konzoli
offlineOTA|Локальный пакет|Local package|Локальний пакет|Lokales Paket|Pakiet lokalny|Paquete local|Paquet local|Pacote local|Místní balíček
checkOTA|Проверь пакет в папке update|Check the package in update|Перевір пакет у теці update|Paket im Ordner update prüfen|Sprawdź pakiet w folderze update|Revisa el paquete en update|Vérifiez le paquet dans update|Confira o pacote em update|Ověřte balíček ve složce update
noUpdates|Обновлений нет|No updates available|Оновлень немає|Keine Updates|Brak aktualizacji|No hay actualizaciones|Aucune mise à jour|Sem atualizações|Žádné aktualizace
changedOS|Версия изменилась|Version changed|Версія змінилася|Version geändert|Wersja się zmieniła|La versión cambió|La version a changé|A versão mudou|Verze se změnila
copiesMade|Копии сохранены рядом с файлами|Copies saved next to originals|Копії збережено поруч із файлами|Kopien neben Originalen gespeichert|Kopie obok oryginałów|Copias junto a los originales|Copies à côté des originaux|Cópias junto aos originais|Kopie uloženy vedle souborů
jackOS|Выход выбран по разъёму|Output set by jack status|Вихід обрано за роз’ємом|Audioausgang automatisch gewählt|Wybrano wyjście audio|Salida según conector|Sortie audio automatique|Saída conforme conector|Výstup vybrán podle konektoru
wifiNeeded|Подключись к Wi-Fi|Connect to Wi-Fi|Підключися до Wi-Fi|Mit WLAN verbinden|Połącz z Wi-Fi|Conéctate a Wi-Fi|Connectez-vous au Wi-Fi|Conecte-se ao Wi-Fi|Připojte Wi-Fi
checkServices|Проверь службы в «Сведения о сети»|Check services in Network info|Перевір служби у відомостях мережі|Dienste unter Netzwerkinfo prüfen|Sprawdź usługi w informacjach o sieci|Revisa servicios en información de red|Vérifiez les services réseau|Confira serviços em Informações de rede|Zkontrolujte síťové služby
usbFormat|Нужен USB · FAT, exFAT или NTFS|USB requires FAT, exFAT or NTFS|Потрібен USB · FAT, exFAT або NTFS|USB · FAT, exFAT oder NTFS erforderlich|USB · FAT, exFAT lub NTFS|USB · FAT, exFAT o NTFS|USB · FAT, exFAT ou NTFS requis|USB · FAT, exFAT ou NTFS|USB · FAT, exFAT nebo NTFS
noUSB|USB не подключён|USB disconnected|USB не підключено|USB nicht verbunden|Odłączono USB|USB desconectado|USB déconnecté|USB desconectado|USB odpojeno
mismatch|Пароли не совпадают|Passwords do not match|Паролі не збігаються|Passwörter stimmen nicht überein|Hasła się różnią|Las contraseñas no coinciden|Mots de passe différents|Senhas diferentes|Hesla se neshodují
pairMode|Проверь режим сопряжения|Check pairing mode|Перевір режим сполучення|Kopplungsmodus prüfen|Sprawdź tryb parowania|Revisa el modo de enlace|Vérifiez le mode d’association|Confira o modo de pareamento|Ověřte režim párování
checkWifi|Проверь сеть и пароль|Check network and password|Перевір мережу та пароль|Netzwerk und Passwort prüfen|Sprawdź sieć i hasło|Revisa red y contraseña|Vérifiez le réseau et le mot de passe|Confira a rede e a senha|Zkontrolujte síť a heslo
noDevice|Устройство недоступно|Device unavailable|Пристрій недоступний|Gerät nicht verfügbar|Urządzenie niedostępne|Dispositivo no disponible|Appareil indisponible|Dispositivo indisponível|Zařízení nedostupné
checkTime|Проверь Wi-Fi и время|Check Wi-Fi and time|Перевір Wi-Fi та час|WLAN und Uhrzeit prüfen|Sprawdź Wi-Fi i czas|Revisa Wi-Fi y hora|Vérifiez le Wi-Fi et l’heure|Confira Wi-Fi e hora|Ověřte Wi-Fi a čas
serviceError|Проверь доступность функции|Check feature availability|Перевір доступність функції|Verfügbarkeit prüfen|Sprawdź dostępność funkcji|Comprueba la disponibilidad|Vérifiez la disponibilité|Confira a disponibilidade|Ověřte dostupnost funkce
retryOS|Попробуй ещё раз|Try again|Спробуй ще раз|Erneut versuchen|Spróbuj ponownie|Inténtalo de nuevo|Réessayez|Tente novamente|Zkuste to znovu
sound|Звуки в меню|Menu sounds|Звуки меню|Menütöne|Dźwięki menu|Sonidos del menú|Sons du menu|Sons do menu|Zvuky nabídky
controlOS|Управление|Controls|Керування|Steuerung|Sterowanie|Controles|Commandes|Controles|Ovládání
coreOS|Ядра|Cores|Ядра|Kerne|Rdzenie|Núcleos|Cœurs|Núcleos|Jádra
backupOS|Резервная копия|Backup|Резервна копія|Sicherung|Kopia zapasowa|Copia de seguridad|Sauvegarde|Backup|Záloha
quickOS|Быстрый режим|Quick mode|Швидкий режим|Schnellmodus|Tryb szybki|Modo rápido|Mode rapide|Modo rápido|Rychlý režim
boostOS|Разгон DDR|DDR overclock|Розгін DDR|DDR-Übertaktung|Podkręcanie DDR|Acelerar DDR|Surcadencer la DDR|Overclock DDR|Přetaktování DDR
`.trim().split('\n')
const responseNames=new Map([['Вкл.','on'],['Выкл.','off'],['Система','system'],['Недоступно','unavailableLCD']])
for(const line of systemCopy){
 const [id,...values]=line.split('|');
 if(values.length!==languages.length)throw Error(id);
 lexicon[id]=values;responseNames.set(values[0],id)
}
lexicon.Options=lexicon.serviceMenu;
function replyLabel(s){
 const key=responseNames.get(s);
 if(key)return T(key);
 if(typeof s!=='string')return s;
 if(s.startsWith('Код совпадает?'))return T('matching')+'  '+s.slice(-6);
 if(s.startsWith('Код Bluetooth'))return 'Bluetooth  '+s.slice(-6);
 if(s.endsWith(' · свободно'))return s.split(' · ')[0]+' · '+T('freeOS');
 return s
}

vocabulary('design','Оформление','Appearance','Оформлення','Darstellung','Wygląd','Aspecto','Apparence','Aparência','Vzhled')

vocabulary('confirmShort','Подтверждать выкл.','Confirm shutdown','Підтвердити вимк.','Ausschalten bestätigen','Potwierdź wyłączenie','Confirmar apagado','Confirmer l’arrêt','Confirmar desligar','Potvrdit vypnutí')

// Metal-owned option pages. Navigation never hands the console to dialog.
const optionStack=[];
let optionJob=null,optionLedBack='',emuData=[];
const scriptWords={
 'LED Settings':'led','Change Password':'passChange','Network Info':'netInfo','System Info':'sysInfo','Update':'updateOS',
 'File Manager':'sysFiles','Advanced':'advancedOS','Tools':'toolsOS','Controller Tester':'testPad',
 'Clear Last Played Collection':'history','Fix Audio':'audioFix','Fix Global Hotkeys':'hotkeyFix','Options':'serviceMenu',
 'DDR Overclock':'boostOS'
}
function toolVerb(raw){
 if(raw.startsWith('Enable '))return 'enableIt';
 if(raw.startsWith('Disable '))return 'disableIt';
 if(raw.startsWith('Restore ')||raw.startsWith('Fix '))return 'restoreIt';
 if(raw.startsWith('Reset '))return 'resetIt';
 if(raw.includes('Delete ')||raw==='Remove ._ Files')return 'deleteIt';
 if(raw.includes('Generate '))return 'createIt';
 if(raw==='USB Drive Mount')return 'connectIt';
 if(raw==='USB Drive Unmount')return 'disconnectIt';
 if(raw.startsWith('Change ')||raw.startsWith('Swap '))return 'changeIt';
 return 'yesIt'
}
function osName(k){
 const r=osLabels.get(k)||k;
 if(scriptWords[r])return T(scriptWords[r]);
 if(r==='Wifi')return 'Wi-Fi';
 if(r==='Options')return T('serviceMenu');
 const v=T(toolVerb(r)),join=s=>s+' · '+v;
 const switchKey={'Remote Services':'remoteOS','Fan':'fanOS','BIOS Check':'biosOS','Quick Mode':'quickOS'}[r.replace(/^(Enable|Disable) /,'')];
 if(switchKey)return join(T(switchKey));
 if(r.includes('USB File Transfer'))return join('USB · MTP');
 if(r.startsWith('USB Drive '))return join(T('usbOS'));
 if(r.includes('m3u files'))return join('PS1 · M3U');
 if(r==='Remove ._ Files')return join('AppleDouble');
 if(r.startsWith('Install.'))return r.slice(8)+' · '+T('installIt');
 if(r.includes('dArkOS Settings'))return 'dArkOS · '+T(r.startsWith('Backup')?'backupOS':'restoreIt');
 if(r.includes('Start+Select'))return join(r.startsWith('Swap')?'START + SELECT / FN + BACK':'START + SELECT');
 if(r.startsWith('Restore Default ')||r.startsWith('Restore ECWolf')||r.startsWith('Reset Retroarch')){
  const app=r.replace(/^(Restore Default |Restore |Reset )/,'').split(' ')[0];
  return join(app+(r.includes('Core')?' · '+T('coreOS'):/Controls|Joystick/.test(r)?' · '+T('controlOS'):''))
 }
 return T(r)
}
const actionWords={wifiOn:'enableIt',wifiOff:'disableIt',wifiJoin:'connectIt',wifiUse:'connectIt',wifiDown:'disconnectIt',wifiForget:'forgetWifi',
 btPair:'pairIt',btConnect:'connectIt',btDisconnect:'disconnectIt',btRemove:'forgetBt',install:'installIt',rollback:'rollbackIt'};
function opVerb(op,arg){return op==='btToggle'?(arg==='on'?'disableIt':'enableIt'):actionWords[op]||'yesIt'}
function translatePage(d,op){
 const dynamic=['btDevice','wifiProfile','browse'].includes(op);
 if(!dynamic||op==='browse'&&d.title==='Файлы')d.title=replyLabel(d.title);
 for(const r of d.rows){
  const k=r[2];
  if(['wifiOn','wifiOff','btToggle'].includes(k)){r[1]=replyLabel(r[1]);continue}
  if(k==='btDevice'){r[1]=replyLabel(r[1]);continue}
  if(k==='wifiProfile'||k==='wifiJoin'||k==='browse'||(op==='browse'&&!k))continue;
  if(k==='install'){r[0]=T('installIt')+' '+r[3];r[1]=replyLabel(r[1]);continue}
  if(k&&actionWords[k]&&k!=='rollback')r[0]=T(actionWords[k]);
  else r[0]=replyLabel(r[0]);
  if(r[1]==='enabled'||r[1]==='disabled')r[1]=T(r[1]==='enabled'?'on':'off');
  else if(r[1]==='Вкл.'||r[1]==='Выкл.')r[1]=replyLabel(r[1])
 }
 return d
}
function optionAsk(name,value,op,arg){
 const verb=opVerb(op,arg),run=ok=>{if(ok)optionRun(op,arg,name)};
 const toggle=['btToggle','wifiOff','wifiOn'].includes(op);
 const action=toggle?name+'   '+value+'  →  '+T(verb==='enableIt'?'on':'off'):
  op==='btPair'?T('trustIt'):op==='rollback'?T('undoOS')+'?':
  op==='install'?name+'?':T(verb)+'?';
 const detail=toggle?'':op==='wifiJoin'?name:osLabels.get('device');
 optionConfirm(action,detail,run,'option',verb)
}
function busyRing(){
 const step=Math.floor(now/85)%12;
 g.save();g.translate(264,138);
 for(let i=0;i<12;i++){
  const phi=(i-3)*Math.PI/6;
  g.globalAlpha=.16+.84*(1-mod(step-i,12)/11);
  circle(7.5*Math.cos(phi),7.5*Math.sin(phi),1.45,hot())
 }
 g.restore();modal.spinStep=Math.floor(now/85)
}
function optionPage(data,replace=false){
 if(!replace)optionStack.push({page,idx:cursor(),rows:menusByPage.device,title:osLabels.get('device')});
 page='device';menusByPage.device=data.rows;positions.device=0;osLabels.set('device',data.title);modal=null;update()
}
function optionBack(){
 const prev=optionStack.pop();page=prev.page;positions[page]=prev.idx;
 if(page==='device'){menusByPage.device=prev.rows;osLabels.set('device',prev.title)}
 else {delete menusByPage.device;osLabels.delete('device')}
 update()
}
function optionProgress(label){
 modal={type:'busy',title:optionJob.label,message:label,note:'dArkOS',choice:0};update()
}
function optionRun(op,arg='',label='dArkOS'){
 if(optionJob)return;
 if(!_host('optionStart',JSON.stringify([op,arg]))){info(label,T('unavailableLCD'));return}
 optionJob={op,arg,label};
 optionProgress(op==='btScan'||op==='wifiScan'?T('scanningOS'):T('waitingOS'))
}
function optionReply(s){
 if(!optionJob)return;
 if(!s)optionJob.canceled=true;
 _host('optionReply',JSON.stringify(s));optionProgress(T('waitingOS'))
}
function optionInput(title){
 modal={type:'search',secret:true,title,names:['abc','EN','123'],layout:0,row:0,col:0,grid:true};q.hidden=false;
 const code=codes[prefs.lang].toUpperCase();
 if(code!=='EN'){layouts[code.toLowerCase()]=layouts[code].map(x=>x.toLowerCase());modal.names.push(code.toLowerCase(),code)}
 q.value='';q.select();q.maxLength=128;modal.row=0;update()
}
layouts.abc=layouts.EN.map(x=>x.toLowerCase());
function optionTick(){
 if(!optionJob)return;
 let raw=_host('optionRead');
 if(!raw)return;
 let msg={};try{msg=JSON.parse(raw)}catch{}
 if(msg.password){optionInput(replyLabel(msg.password));return}
 if(msg.confirm){optionConfirm(replyLabel(msg.confirm),msg.note,ok=>optionReply(ok?'yes':''));return}
 if(msg.progress){optionProgress(replyLabel(msg.progress));return}
 if(msg.result){optionJob.result=msg.result;return}
 // EOF confirms the child has released BlueZ / NetworkManager.
 const job=optionJob,d=job.result;optionJob=null;
 if(modal?.secret)exitSearch(false);
 modal=null;
 if(job.canceled){update();return}
 if(!d){info(job.label,T('stoppedOS'));return}
 if(d.refresh)_host('optionRefresh');
 if(d.rows){optionPage(translatePage(d,job.op),['wifiOff','wifiOn','btToggle'].includes(job.op));return}
 if(d.message==='Готово'&&page==='device'){
  if(job.op==='btPair'||job.op==='btRemove'||job.op==='btDisconnect'||job.op==='btConnect'||job.op==='wifiForget'||job.op==='wifiUse'||job.op==='wifiDown'||job.op==='wifiJoin'||job.op==='install'||job.op==='rollback')
   while(page==='device')optionBack()
 }
 info(replyLabel(d.message),d.note?replyLabel(d.note):job.label)
}
function optionConfirm(message,note,handler,tool='option',verb='yesIt'){
 modal={type:'clear',tool,verb,choice:0,title:'dArkOS   /   '+T('serviceMenu'),message,note,handler};update()
}
function optionAccept(){
 const [name,value,op,arg,ask]=menuKey();
 if(!op){info(name,value);return}
 if(op==='back'){optionBack();return}
 if(op==='chooseTheme'){
  save();
  if(!_host('theme',arg))info(T('interfaceTheme'),T('unavailableLCD'));
  return
 }
 if(op==='emuSystem'){emuPage(arg);return}
 if(op==='emuChoice'){
  const [id,e,k]=arg;
  if(!_host('emuApply',id,e,k)?.length){info(name,T('unavailableLCD'));return}
  prefs.emu={...prefs.emu,[id]:[e,k]};save();
  optionBack();menusByPage.device=emuRows();update();return
 }
 const run=()=>optionRun(op,arg,name);
 if(ask||actionWords[op]||op==='btToggle')optionAsk(name,value,op,arg);else run()
}
function emuInit(){
 emuData=_host('emuList')||[];
 prefs.emu=_host('emuCurrent')||{};
}
function emuRows(){
 return emuData.filter(([id,e])=>!e).map(([id])=>[labelForSystem(id),prefs.emu?.[id]?.filter(Boolean).join(' · ')||'dArkOS','emuSystem',id])
}
function emuPage(sys){
 const rows=sys?emuData.filter(([id])=>id===sys).map(p=>[p.slice(1).filter(Boolean).join(' · ')||'dArkOS',p.slice(1).join()===((prefs.emu?.[sys]||['','']).join()),'emuChoice',p]):emuRows();
 if(!rows.length){info(T('emuTitle'),'—');return}
 optionPage({title:sys?labelForSystem(sys):T('emuTitle'),rows})
}
vocabulary('emuTitle','Эмуляторы','Emulators','Емулятори','Emulatoren','Emulatory','Emuladores','Émulateurs','Emuladores','Emulátory')
vocabulary('interfaceTheme','Тема интерфейса','Interface theme','Тема інтерфейсу','Oberflächendesign','Motyw interfejsu','Tema de interfaz','Thème de l’interface','Tema da interface','Motiv rozhraní')
function deviceTool(key){
 if(key==='interfaceTheme'){
  const themes=_host('themes')||[];
  optionPage({title:T(key),rows:[['RG52 Metal',true,'back'],...themes.map(name=>[name,false,'chooseTheme',name])]});
  return true
 }
 if(key==='ScreenScraper'){save();_host('stock');return true}
 if(page==='device'){optionAccept();return true}
 if(key==='emuTitle'){emuPage();return true}
 if(key==='Wi-Fi'||key==='Bluetooth'||key==='updateOS'){
  optionRun(key==='Wi-Fi'?'wifi':key==='Bluetooth'?'bt':'update','',T(key));return true
 }
 const name=scriptsOS.get(key);if(!name)return false;
 const task=({'Wifi.sh':'wifi','Bluetooth.sh':'bt','Update.sh':'update','Network Info.sh':'network','System Info.sh':'system','351Files.sh':'browse','File Manager.sh':'browse'})[name];
 if(task)optionRun(task,'',osName(key));
 else if(name==='LED Settings.sh'){optionLedBack=page;page='led';update()}
 else if(name==='Advanced/Controller Tester.sh'){modal={type:'padTest',title:T('testPad'),message:T('hold'),choice:0};update()}
 else if(name==='Advanced/Clear Last Played Collection.sh'){modal={type:'clear',title:T('history'),message:T('erase'),choice:0};update()}
 else if(name.startsWith('Tools/')||/Quick Mode|dArkOS Settings/.test(name))info(osName(key),T('stockOnly')+' · START → Options');
 else{
  const note=name.includes('Remote Services')?'SSH · SMB · File Browser':name.includes('PPSSPP')?'PPSSPP · '+T('controlOS')+' + '+T('settings'):name.includes('Disable Fan')?T('fanWarn'):name.includes('m3u')?'PS1 · M3U':'RG52 Mini';
  optionConfirm(osName(key)+'?',note,ok=>{if(ok)optionRun('tool',name,osName(key))},key,toolVerb(osLabels.get(key)))
 }
 return true
}

// Launch counts come from ES, durations exist only for timed Metal sessions.
let timedGame=null;
vocabulary('totalPlay hourUnit minuteUnit','Всего в играх|ч|м','Total play time|h|m','Усього в іграх|год|хв',
 'Spielzeit gesamt|Std.|Min.','Łącznie w grach|godz.|min','Tiempo total|h|min','Temps de jeu|h|min','Tempo total|h|min','Celkem ve hrách|h|min')
function playLabel(ms,all=false){
 const h=T('hourUnit'),m=T('minuteUnit'),n=Math.floor(ms/60000);
 if(!ms&&!all)return '—';
 if(ms&&n<1)return '<1 '+m;
 return (n>=60?Math.floor(n/60)+' '+h+' ':'')+n%60+' '+m
}
function timedFinish(ms){
 const id=timedGame;timedGame=null;
 if(!id||!Number.isSafeInteger(ms)||ms<1000)return;
 prefs.playMS??={};prefs.playMS[id]=(prefs.playMS[id]||0)+ms;
 save()
}

vocabulary('gameTime','Время в игре','Time played','Час у грі','Spielzeit','Czas gry','Tiempo de juego','Temps de jeu','Tempo de jogo','Čas ve hře')
function drawGamePreview(item){
 const playing=drawClip(item),art=!playing&&item.art&&imageFor(item.art);
 if(art&&art.complete&&art.naturalWidth&&art.naturalHeight){
  const scale=Math.min(200/art.naturalWidth,148/art.naturalHeight);
  const w=art.naturalWidth*scale,h=art.naturalHeight*scale;
  shadow(5,'#000',()=>box(412.5-w/2,150-h/2,w,h,'#101010'),2);
  sprite(art,412.5,150,w,h);
  box(412.5-w/2,150-h/2,w,.58,'#ffffff8a')
 }else if(!playing){
  emblem(ids.indexOf(item.sys),412,134,82,42,1,item.sys);
  center(item.title,412,181,11,white,184,580)
 }
 edge('M316 229H508','#ffffff42',.55);
 write(T('gameTime'),318,241,11,white,101,'left',520);
 right(playLabel(prefs.playMS?.[item.id]),506,241,11.8,hot(),82,630)
}

vocabulary('holdPower powerOptions directOff stopping restarting',
 'Удержание POWER|Меню питания|Выключить|Выключение консоли…|Перезагрузка…',
 'Hold POWER|Power menu|Shut down|Shutting down…|Restarting…',
 'Утримання POWER|Меню живлення|Вимкнути|Вимкнення консолі…|Перезапуск…',
 'POWER halten|Energiemenü|Ausschalten|Wird ausgeschaltet…|Neustart…',
 'Przytrzymaj POWER|Menu zasilania|Wyłącz|Wyłączanie konsoli…|Ponowne uruchamianie…',
 'Mantener POWER|Menú de energía|Apagar|Apagando la consola…|Reiniciando…',
 'Maintenir POWER|Menu énergie|Éteindre|Arrêt de la console…|Redémarrage…',
 'Segurar POWER|Menu de energia|Desligar|Desligando o console…|Reiniciando…',
 'Podržet POWER|Menu napájení|Vypnout|Vypínání konzole…|Restartování…')
function finishPower(action){
 if(page==='power')page=powerOrigin;
 save();
 if(action==='sleep'){_host('system','sleep');update();return}
 modal={type:'goodbye',title:T(action),action,start:now};update()
}
function powerHeld(){
 if(optionJob||modal?.type==='launch'||modal?.type==='goodbye')return;
 if(prefs.directOff===true){finishPower('shutdown');return}
 if(modal?.type==='search')exitSearch(false);
 modal=null;
 if(palette)finishPalette(false);
 if(page!=='power')powerMenu();
 positions.power=0;update()
}
function drawGoodbye(m){
 // Keep the last frame visible until dArkOS takes over.
 const t=clamp((now-m.start)/1050);
 drawIntro({action:m.action,start:now-1450*t});
 if(t>=1&&!m.sent){m.sent=true;_host('system',m.action)}
}
let hudPower='',hudConfirm=false;
function hudPowerKey(key){
 if(key==='POWER'){
  hudPower='menu';quickRow=0;hudConfirm=false;quickConfirm=0;quickPage='';
  if(prefs.directOff===true)_host('power');
  return true
 }
 if(key==='open'){hudPower='';return false}
 if(hudPower!=='menu')return false;
 const a=menusByPage.power;
 if(key==='B'){
  if(hudConfirm)hudConfirm=false;else _host('close')
 }else if(hudConfirm){
  if(key==='LEFT'||key==='RIGHT')quickConfirm=1-quickConfirm;
  if(key==='A'){
   hudConfirm=false;
   if(quickConfirm)_host(a[quickRow]==='restart'?'restart':'power')
  }
 }else if(key==='LEFT'||key==='RIGHT')quickRow=mod(quickRow+(key==='RIGHT'?1:-1),3);
 else if(key==='A'){
  if(a[quickRow]==='sleep')_host('sleep');
  else if(prefs.confirmOff===false)_host(a[quickRow]==='restart'?'restart':'power');
  else{hudConfirm=true;quickConfirm=1}
 }
 return true
}
function quickGoodbye(action){hudPower=action;hudConfirm=false}
vocabulary('confirmOff','Подтверждение выключения','Confirm shutdown','Підтвердження вимкнення','Ausschalten bestätigen','Potwierdź wyłączenie','Confirmar apagado','Confirmer l’arrêt','Confirmar desligamento','Potvrdit vypnutí')
vocabulary('restartIt','Перезагрузить','Restart','Перезавантажити','Neu starten','Uruchom ponownie','Reiniciar','Redémarrer','Reiniciar','Restartovat')
function drawHudPower(){
 _host('powerLayer');
 powerPanel(quickRow,hudConfirm,quickConfirm,hudPower==='menu'?'':hudPower)
}
function powerPanel(row,confirm,choice,end=''){
 const ids=menusByPage.power,selected=ids[row];
 const label=k=>T(k==='restart'?'restartIt':k==='shutdown'?'directOff':'sleep');
 polygon(61,62,406,173,vert(62,235,[[0,skin[2]],[.16,skin[3]],[1,'#0a0a0d']]),skin[1],1.1,11);
 edge('M63 74L74 63H218',hot(),1.1);flare(144,63,45,5);
 center(end?'dArkOS':T('power'),264,81,15.2,white,298,660);
 edge('M77 98H451',steel,.7);
 if(end){
  powerIcon(end,264,139,1.05);
  center(T(end==='restart'?'restarting':'stopping'),264,184,15,white,354,640);
  edge('M163 208H365',hot(),1.4);flare(264,208,80,7);return
 }
 if(confirm){
  powerIcon(selected,264,121,.63);
  center(label(selected)+'?',264,151,14,white,344,620);
  for(let i=0;i<2;i++){
   const x=106+i*162;
   if(i===choice)highlight(x,170,154,26);
   else polygon(x,170,154,26,'#232326');
   center(i?label(selected):T('cancel'),x+77,183,12.4,white,138,590)
  }
 }else ids.forEach((v,i)=>{
  const x=139+125*i,chosen=i===row;
  polygon(x-59,107,118,90,chosen?vert(107,197,[[0,tint(.24)],[1,tint(.06)]]):'#ffffff06',chosen?hot():'#ffffff32',chosen?1.35:.65,6);
  if(chosen)flare(x,197,36,4);
  powerIcon(v,x,140,.9,chosen?hot():white);
  center(label(v),x,178,12.7,chosen?hot():white,109,chosen?640:540)
 });
 edge('M77 205H451',steel,.7);
 badge(162,220,'B');write(T('back'),176,220,10.7,white,75);
 badge(278,220,'A');write(T('choose'),292,220,10.7,white,87)
}

vocabulary('answerYes answerNo','Да|Нет','Yes|No','Так|Ні','Ja|Nein','Tak|Nie','Sí|No','Oui|Non','Sim|Não','Ano|Ne')

// Flat monochrome marks are cached at the same scale on still and moving cards.
const localMarks=['3ds','n3ds','pico-8','pico8','scummvm','wolf','wolf3d'];
function localMark(id,x,y,w,h,a){
 const key='mark-'+id;
 if(!symbolTiles.has(key))symbolTiles.set(key,surface(64,46,()=>{
  g.save();g.translate(32,23);g.lineJoin='round';g.lineCap='round';
  if(id==='3ds'||id==='n3ds'){
   round(-18,-21,36,19,3,null,white,2.1);round(-12,-18,24,13,1,null,white,1.4);
   round(-19,1,38,19,3,null,white,2.1);round(-9,4,18,13,1,null,white,1.5);
   edge('M-16 10h5m-2.5 -2.5v5',white,1.6);circle(13,11,1.4,white);circle(16,8,1.4,white)
  }else if(id==='pico8'||id==='pico-8'){
   round(-19,-19,38,38,5,null,white,2.3);
   ['0110110','1111111','1111111','1111111','0111110','0011100','0001000'].forEach((row,j)=>{
    for(let i=0;i<7;i++)if(row[i]==='1')box(-12.25+3.5*i,-10.5+3.5*j,3.55,3.55,white)
   })
  }else if(id==='scummvm'){
   edge('M-21 -15H12V6H-5L-14 14V6H-21ZM-14 -7h18m-18 6h10',white,2.4);
   path('M7 1L24 12L17 13L21 20L17 22L13 14L7 19Z',white)
  }else if(id==='wolf'||id==='wolf3d'){
   edge('M-21 -19L-8 -12H8L21 -19L17 -3L20 4L5 17L0 20L-5 17L-20 4L-17 -3ZM-12 -3L-5 2L-3 10H3L5 2L12 -3M-5 10L0 15L5 10',white,2.4)
  }else{
   edge('M-17 -17H14L18 -13V17H-18V-17ZM-11 -17V-4H11V-17M-11 17V9H11V17M-6 10V16M0 10V16M6 10V16',white,2.2)
  }
  g.restore()
 }));
 const k=Math.min(w/50,h/42);
 sprite(symbolTiles.get(key),x,y,k*64,k*46,a)
}

// The list of minute values is validated independently on both sides.
vocabulary('dimMinutes sleepMinutes dimTarget whenIdle onCable sleepFirst minuteShort',
 'Снижение яркости|Спящий режим|Яркость до 10%|От последнего действия|Даже на зарядке|Сон раньше затемнения|мин',
 'Dim screen|Sleep mode|Dim to 10%|Since last input|Even while charging|Sleep before dimming|min',
 'Зниження яскравості|Режим сну|Яскравість до 10%|Від останньої дії|Навіть на зарядці|Сон до затемнення|хв',
 'Bildschirm dimmen|Ruhezustand|Auf 10 % dimmen|Ab letzter Eingabe|Auch beim Laden|Schlaf vor Dimmen|Min.',
 'Przyciemnienie|Uśpienie|Jasność do 10%|Od ostatniej czynności|Także przy ładowaniu|Najpierw uśpienie|min',
 'Atenuar pantalla|Suspensión|Brillo al 10%|Desde la última acción|Incluso al cargar|Suspensión antes del brillo|min',
 'Baisser la luminosité|Mise en veille|Luminosité à 10 %|Depuis la dernière action|Même en charge|Veille avant baisse|min',
 'Reduzir o brilho|Modo de espera|Brilho a 10%|Desde a última ação|Mesmo carregando|Suspender antes de escurecer|min',
 'Ztlumení jasu|Režim spánku|Jas na 10 %|Od poslední akce|I při nabíjení|Nejprve spánek|min')
lexicon.idleMenu=lexicon.sleep;
const idleDelays=[0,1,5,10,20,30];
function setIdleTimers(){
 if(!idleDelays.includes(prefs.dimMinutes))prefs.dimMinutes=5;
 if(!idleDelays.includes(prefs.sleepMinutes))prefs.sleepMinutes=10;
 _host('idleConfig',prefs.dimMinutes,prefs.sleepMinutes)
}
function changeIdle(k,step){
 prefs[k]=idleDelays[mod(idleDelays.indexOf(prefs[k])+step,idleDelays.length)];
 setIdleTimers();save();update()
}
function idleRows(){
 return menusByPage.idleMenu.map(k=>[T(k),prefs[k]?prefs[k]+' '+T('minuteShort'):T('off')])
}
function idlePreview(){
 const dim=menuKey()==='dimMinutes',x=106;
 const first=prefs.sleepMinutes&&prefs.dimMinutes&&prefs.sleepMinutes<=prefs.dimMinutes;
 circle(x,133,41,null,'#ffffff2a',.9);
 circle(x,133,46,null,'#ffffff12',.8);
 aura(x,133,44,44,tint(.17));
 if(dim){
  circle(x,133,12,tint(.17),hot(),2.1);
  for(let n=0;n<12;n++){
   g.save();g.translate(x,133);g.rotate(n*Math.PI/6);edge('M0 -19V-26',hot(),2.2);g.restore()
  }
 }else powerIcon('sleep',x,133,1.08);
 center(T(dim?'dimTarget':'sleepMinutes'),x,198,13.4,white,172,620);
 center(T(dim&&first?'sleepFirst':dim?'whenIdle':'onCable'),x,224,10.7,dim&&first?hot():muted,172,520)
}

vocabulary('smartCPU smartPower smartRaises smartLoad',
 'Умный режим нагрузки|Экономит заряд|Частота CPU растёт|вместе с нагрузкой',
 'Smart CPU mode|Saves battery|CPU speed rises|as demand increases',
 'Розумний режим|Економить заряд|Частота CPU зростає|разом із навантаженням',
 'Intelligenter CPU-Modus|Spart Akkuleistung|Der CPU-Takt steigt|mit der Auslastung',
 'Tryb inteligentny|Oszczędza baterię|Taktowanie CPU rośnie|wraz z obciążeniem',
 'Modo inteligente|Ahorra batería|La frecuencia de CPU|sube con la carga',
 'Mode intelligent|Économise la batterie|La fréquence du CPU|augmente avec la charge',
 'Modo inteligente|Poupa bateria|A frequência da CPU|sobe com a carga',
 'Chytrý režim|Šetří baterii|Frekvence CPU roste|podle zátěže')
vocabulary('smartWarning','Возможны микрофризы','Brief stutters possible','Можливі мікрофризи','Kurze Ruckler möglich','Możliwe przycięcia','Puede haber tirones','Saccades possibles','Podem ocorrer travadas','Možné krátké záseky')
let smartUnavailable=false;
function syncSmart(){
 smartUnavailable=_host('smartCPU',prefs.smartCPU!==false)===false
}
function changeSmart(){
 const on=prefs.smartCPU===false;
 if(_host('smartCPU',on)===false){info(T('smartCPU'),T('unavailableLCD'));return}
 smartUnavailable=false;prefs.smartCPU=on;save();update()
}
function smartPreview(){
 const x=106,y=119;
 g.save();g.translate(x,y);
 aura(0,0,45,43,tint(.18));
 circle(0,0,42,null,'#ffffff25',.8);
 circle(0,0,38,null,'#ffffff35',.6);
 round(-21,-21,42,42,4,null,hot(),2.1);
 for(let i=0;i<4;i++){
  edge('M-12 -21v-6 M0 -21v-6 M12 -21v-6',hot(),2);
  g.rotate(Math.PI/2)
 }
 path('M4 -16L-12 3H-2L-5 16L12 -4H2Z',white);
 g.restore();
 center(T(smartUnavailable?'unavailableLCD':'smartPower'),106,175,13.2,white,174,640);
 center(T('smartRaises'),106,195,11.3,muted,172,510);
 center(T('smartLoad'),106,211,11.3,muted,172,510)
 center(T('smartWarning'),106,234,10.8,hot(),174,570)
}

// The chevrons follow the rendered width including the canvas maxWidth limit.
// Return the left tip for label layout and the decrement hit target.
function choiceArrows(value,rightEdge,y,size,weight,maxWidth,color){
 const previous=g.font;
 g.font=weight+' '+size+'px Tektur,Arial,sans-serif';
 const w=typeof value==='boolean'?14:Math.min(maxWidth,g.measureText(String(value)).width);
 g.font=previous;
 const tip=rightEdge-w-10;
 edge('M'+(tip+3)+' '+(y-3)+'l-3 3 3 3M'+(rightEdge+7)+' '+(y-3)+'l3 3 -3 3',color,1);
 return tip
}
