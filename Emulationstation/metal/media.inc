// The parent ES may not flush gamelist.xml until exit. Index downloaded
// media once per directory rather than probing every suffix for every ROM.
struct MediaIndex {
 std::map<string,std::map<string,string>> dirs;
 static string lower(string s){for(auto& c:s)if(c>='A'&&c<='Z')c+='a'-'A';return s;}
 static string parent(const string& s){return s.substr(0,s.find_last_of('/'));}
 static bool valid(const string& s){struct stat st{};return !s.empty()&&!stat(s.c_str(),&st)&&S_ISREG(st.st_mode)&&st.st_size>0;}
 const std::map<string,string>& folder(const string& p){
  auto entry=dirs.emplace(p,std::map<string,string>{});
  auto& files=entry.first->second;
  if(entry.second)if(auto dir=opendir(p.c_str())){
   while(auto f=readdir(dir))if(f->d_name[0]!='.')files[lower(f->d_name)]=f->d_name;
   closedir(dir);
  }
  return files;
 }
 string find(const string& path,const string& rootFolder,bool video=false){
  auto name=path.substr(path.find_last_of('/')+1);
  auto stem=lower(name.substr(0,name.find_last_of('.')));
  auto local=parent(path);
  const char* images[]={"-image.png","-image.jpg","-image.jpeg","-image.webp",".png",".jpg",".jpeg",".webp","-thumb.png","-thumb.jpg","-thumb.webp",nullptr};
  const char* clips[]={"-video.mp4",".mp4","-video.webm",".webm","-video.mkv",".mkv",nullptr};
  for(auto& location:{local,rootFolder}){
   if(location.empty())continue;
   string dir=location+(video?"/videos":"/images");
   auto& files=folder(dir);
   if(!files.empty())for(auto ext=video?clips:images;*ext;ext++){
    auto f=files.find(stem+*ext);
    if(f!=files.end()&&valid(dir+"/"+f->second))return dir+"/"+f->second;
   }
   if(local==rootFolder)break;
  }
  return {};
 }
};
