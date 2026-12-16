using System;
using System.IO;
using System.Diagnostics;
class Play {
 static int Main(string[] args){
 string root=AppDomain.CurrentDomain.BaseDirectory;
 var info=new ProcessStartInfo(Path.Combine(root,"GodotBuild","Godot_v4.4.1-stable_win64.exe"),args.Length==1 && args[0]=="--test" ? "--headless --quit-after 5" : "");
 info.WorkingDirectory=Path.Combine(root,"Rush");
 info.UseShellExecute=false;
 info.EnvironmentVariables["APPDATA"]=Path.Combine(root,"GodotBuild");
 using(var game=Process.Start(info)){game.WaitForExit();return game.ExitCode;}
 }
}
