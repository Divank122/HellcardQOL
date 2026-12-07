using System;
using System.IO;
using System.Linq;
using System.Collections.Generic;
using System.Diagnostics;
using System.Reflection;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using Microsoft.Win32;

[assembly: AssemblyTitle("Hellcard QOL")]
[assembly: AssemblyProduct("Hellcard QOL")]
[assembly: AssemblyDescription("Unofficial quality-of-life mod for Hellcard")]
[assembly: AssemblyCopyright("Original mod code © 2026 Divank122 and contributors")]
[assembly: AssemblyVersion("1.1.1.0")]

class HellcardQol {
    const string OriginalHash = "b13589add766a7b076ba70a8e079c8f7a92598db9e9b3bc5728cf18cbf1a3a2a";
    const string CopyName = "Hellcard_QOL.exe";
    const string ProfileFolder = "R2G_HC_QOL";
    const string Marker = "hellcard-qol-v1.txt";
    const int CodeVA = 0x10c9000, SectionOffset = 0xc8d200;
    static readonly string[] Names = "bleeding blighted brainfogged clumsy distracted doomed feeble hoarder inflation limited_healthcare out_of_stock overencumbered pacifist reckless restock scatterbrained stronger_bosses stronger_monsters tougher_monsters".Split();
    static readonly int[] Points = {2,1,2,2,3,1,1,2,3,1,2,2,3,2,1,3,1,2,2};
    static byte[] Bytes(string s) {return Encoding.ASCII.GetBytes(s);}
    const string AlertAsset = @"effects\qol_card_alert.cug";
    static byte[] Resource(string name) {
        using(var input=Assembly.GetExecutingAssembly().GetManifestResourceStream(name))
        using(var output=new MemoryStream()) {input.CopyTo(output);return output.ToArray();}
    }
    static void PrepareEffects(string directory) {
        var stock=File.ReadAllBytes(Path.Combine(directory,"ccg_memstr.pac"));
        for(int i=0;i<stock.Length;i++) stock[i]^=255;
        var paths=new[]{AlertAsset,@"effects\qol_card_gold.cug"};
        var effects=paths.Select(path=>Resource(Path.GetFileName(path))).ToArray();
        int extra=paths.Sum(path=>2+Bytes(path).Length+8);
        using(var stream=new MemoryStream())
        using(var writer=new BinaryWriter(stream))
        using(var reader=new BinaryReader(new MemoryStream(stock))) {
            int count=reader.ReadInt32();
            if(count<1||count>100000) throw new InvalidDataException("资源包目录无效。");
            writer.Write(count+paths.Length);
            var menus = new List<byte[]>();
            int effectOffset = checked(stock.Length + extra);
            int menuOffset = checked(effectOffset + effects.Sum(effect => effect.Length));
            for(int i=0;i<count;i++) {
                ushort length=reader.ReadUInt16();
                byte[] key=reader.ReadBytes(length);
                int source=reader.ReadInt32(), size=reader.ReadInt32();
                string name=Encoding.ASCII.GetString(key);
                writer.Write(length);writer.Write(key);
                if(name==@"frames\options_menu\options_menu.proto_frm" ||
                   name==@"frames\options_menu\options_menu_big.proto_frm") {
                    var frame = new byte[size];
                    Buffer.BlockCopy(stock,source,frame,0,size);
                    var menu = ProgressMenu.Build(frame);
                    menus.Add(menu);
                    writer.Write(menuOffset);writer.Write(menu.Length);
                    menuOffset = checked(menuOffset + menu.Length);
                } else {
                    writer.Write(checked(source+extra));writer.Write(size);
                }
            }
            if(menus.Count!=2) throw new InvalidDataException("找不到完整的设置菜单。");
            for(int i=0;i<paths.Length;i++) {
                byte[] key=Bytes(paths[i]), effect=effects[i];
                writer.Write((ushort)key.Length);writer.Write(key);
                writer.Write(effectOffset);writer.Write(effect.Length);effectOffset+=effect.Length;
            }
            reader.BaseStream.CopyTo(stream);
            foreach(var effect in effects) writer.Write(effect);
            foreach(var menu in menus) writer.Write(menu);
            var packed=stream.ToArray();
            for(int i=0;i<packed.Length;i++) packed[i]^=255;
            string path=Path.Combine(directory,"qol_memstr.pac");
            if(File.Exists(path)&&File.ReadAllBytes(path).SequenceEqual(packed))return;
            string stage=path+"."+Guid.NewGuid().ToString("N")+".tmp";
            try {
                File.WriteAllBytes(stage,packed);
                if(File.Exists(path)) File.Replace(stage,path,null); else File.Move(stage,path);
            } finally {if(File.Exists(stage)) File.Delete(stage);}
        }
    }
    static string Hash(byte[] b) {using(var h=SHA256.Create()) return BitConverter.ToString(h.ComputeHash(b)).Replace("-","").ToLowerInvariant();}
    static void Put(byte[] b,int at,byte[] v) {Buffer.BlockCopy(v,0,b,at,v.Length);}
    static void Int(byte[] b,int at,int v) {Put(b,at,BitConverter.GetBytes(v));}
    static void Branch(byte[] b,int at,int sourceVA,int targetVA,byte op) {
        b[at]=op; Int(b,at+1,targetVA-sourceVA-5);
    }
    static int[] LegacyOptionOrder() {
        var ids=Enumerable.Range(0,Names.Length).ToList();
        using(var rng=RandomNumberGenerator.Create()) {
            var keys=new byte[4]; var order=new List<int>();
            // Older launchers expect this permutation in the profile marker.
            while(ids.Count>0) {
                var pool=ids.Where(i=>order.Count>=2 || Points[i]==order.Count+1).ToArray();
                rng.GetBytes(keys); int pick=pool[BitConverter.ToUInt32(keys,0)%(uint)pool.Length];
                order.Add(pick); ids.Remove(pick);
            }
            return order.ToArray();
        }
    }
    static byte[] Build(byte[] original) {
        if(Hash(original)!=OriginalHash) throw new InvalidDataException("游戏版本不匹配。仅支持 Steam 正式版 1.1.260204。");
        byte[] victory=Resource("victory.bin");
        var section=new List<byte>(victory);
        section.AddRange(new byte[0x2b0-section.Count]);
        section.AddRange(Resource("fullscreen.bin"));
        section.AddRange(new byte[0x400-section.Count]);
        section.AddRange(Resource("hand_feedback.bin"));
        section.AddRange(new byte[0xbc0-section.Count]);
        section.AddRange(Resource("camera.bin"));
        section.AddRange(new byte[0xe30-section.Count]);
        section.AddRange(Bytes("qol_red_glow"));
        section.AddRange(new byte[0xe40-section.Count]);
        section.AddRange(Bytes(AlertAsset));section.Add(0);
        section.AddRange(new byte[0xe80-section.Count]);
        section.AddRange(Resource("battle_input.bin"));
        int rawSize=(section.Count+511)&~511;
        var pinFile=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData),ProfileFolder,"monster-outline.on");
        byte[] pinPath=Encoding.Unicode.GetBytes(pinFile+"\0");
        string displayFile=Path.Combine(Path.GetDirectoryName(pinFile),"fullscreen-display.bin");
        byte[] displayPath=Encoding.Unicode.GetBytes(displayFile+"\0");
        byte[] stagePath=Encoding.Unicode.GetBytes(displayFile+".tmp\0");
        int glowState=(64+pinPath.Length+3)&~3, displayState=glowState+12;
        int stateSize=displayState+84+displayPath.Length+stagePath.Length, stateRawSize=(stateSize+511)&~511;
        if(stateSize>0xfe0) throw new IOException("模组存档路径过长。");
        byte[] profileCode=Resource("fullscreen_profile.bin"), glow=Resource("conditional_glow.bin");
        const int glowOffset=0x400;
        if(profileCode.Length>glowOffset)throw new InvalidDataException("模组代码段重叠。");
        const int settingsOffset=0xa00;
        byte[] settings=Resource("progress_settings.bin");
        if(glowOffset+glow.Length>settingsOffset) throw new InvalidDataException("设置模块与卡牌光效模块重叠。");
        string ratesFile=Path.Combine(Path.GetDirectoryName(pinFile),"progress-rates.bin");
        byte[] ratesPath=Encoding.Unicode.GetBytes(ratesFile+"\0");
        byte[] ratesStage=Encoding.Unicode.GetBytes(ratesFile+".tmp\0");
        int pathsOffset=settingsOffset+settings.Length;
        byte[] screen=new byte[pathsOffset+4+ratesPath.Length+ratesStage.Length];
        Put(screen,settingsOffset,settings);
        Int(screen,pathsOffset,ratesPath.Length);
        Put(screen,pathsOffset+4,ratesPath);
        Put(screen,pathsOffset+4+ratesPath.Length,ratesStage);
        Put(screen,0,profileCode);Put(screen,glowOffset,glow);
        const int screenVA=CodeVA+0x2000;
        int screenRawSize=(screen.Length+511)&~511, dataOffset=SectionOffset+rawSize, screenOffset=dataOffset+stateRawSize;
        var b=new byte[screenOffset+screenRawSize];Put(b,0,original);Put(b,SectionOffset,section.ToArray());
        Put(b,dataOffset+64,pinPath);
        Int(b,dataOffset+52,displayState);
        Int(b,dataOffset+56,displayPath.Length);
        Int(b,dataOffset+60,glowState);
        Put(b,dataOffset+displayState+84,displayPath);
        Put(b,dataOffset+displayState+84+displayPath.Length,stagePath);
        Put(b,screenOffset,screen);
        int hitTest=screenVA+BitConverter.ToInt32(screen,0), remember=screenVA+BitConverter.ToInt32(screen,4);
        // The first five bytes are the hand-feedback trampoline. Each following
        // table entry is relative to the start of the conditional glow module.
        Func<int,int> glowEntry=i=>screenVA+glowOffset+BitConverter.ToInt32(glow,5+4*i);
        Branch(b,0x4d821f,0x8d8e1f,glowEntry(1),0xe9);
        Branch(b,0x4de0ab,0x8decab,glowEntry(2),0xe9);
        Branch(b,0x59f111,0x99fd11,glowEntry(3),0xe8);
        Branch(b,0x4d8082,0x8d8c82,glowEntry(4),0xe9);
        Branch(b,0x4353e7,0x835fe7,glowEntry(5),0xe9);
        Branch(b,0x4d822c,0x8d8e2c,glowEntry(6),0xe9);
        Branch(b,0x4dcb5e,0x8dd75e,glowEntry(7),0xe9);
        Branch(b,0x4cf14e,0x8cfd4e,glowEntry(8),0xe8);
        Branch(b,0x4d001b,0x8d0c1b,glowEntry(9),0xe8);
        Branch(b,0x4d00c0,0x8d0cc0,glowEntry(10),0xe8);
        Branch(b,0x1a1527,0x5a2127,hitTest,0xe8);
        Branch(b,0x19fb7e,0x5a077e,remember,0xe8);
        Branch(b,0x1a02bc,0x5a0ebc,remember,0xe8);
        Branch(b,0x1a0f1a,0x5a1b1a,screenVA+BitConverter.ToInt32(screen,8),0xe9);
        Branch(b,0x1a0ff7,0x5a1bf7,screenVA+BitConverter.ToInt32(screen,12),0xe9);
        Branch(b,0x1a1088,0x5a1c88,screenVA+BitConverter.ToInt32(screen,16),0xe9);
        // Select the monitor before resetting D3D, then use its bounds for
        // both the borderless presentation and the native game window.
        Branch(b,0x127be9,0x5287e9,CodeVA+0x2e9,0xe8);
        Branch(b,0x1b5ede,0x5b6ade,CodeVA+0x312,0xe9);
        Branch(b,0x1a1279,0x5a1e79,CodeVA+0x353,0xe9);
        Func<int,int> awardEntry=i=>CodeVA+BitConverter.ToInt32(victory,4*i);
        Func<int,int> settingsEntry=i=>screenVA+settingsOffset+BitConverter.ToInt32(settings,5+4*i);
        Branch(b,0x489aec,0x88a6ec,settingsEntry(1),0xe9);
        Branch(b,0x48a6c7,0x88b2c7,settingsEntry(0),0xe9);
        // Both result paths credit class unlock XP. The second also records unscaled score.
        Branch(b,0x5f40ca,0x9f4cca,awardEntry(2),0xe8);
        b[0x5f40cf]=b[0x5f40d0]=0x90;
        Branch(b,0x5f40d3,0x9f4cd3,awardEntry(2),0xe8);
        b[0x5f40d8]=b[0x5f40d9]=0x90;
        Branch(b,0x3f1c90,0x7f2890,awardEntry(3),0xe8);
        Branch(b,0x57ca6f,0x97d66f,awardEntry(1),0xe9);
        // Add a read/execute-only section without modifying any existing section layout.
        int h=0x360;Put(b,h,Bytes(".hcqol"));Int(b,h+8,section.Count);Int(b,h+12,CodeVA-0x400000);
        Int(b,h+16,rawSize);Int(b,h+20,SectionOffset);Int(b,h+36,0x60000020);
        // The affordability check and mouse gesture share a UI-thread data page.
        h+=40;Put(b,h,Bytes(".hqdata"));Int(b,h+8,0xfe8);Int(b,h+12,CodeVA-0x400000+4096);
        Int(b,h+16,stateRawSize);Int(b,h+20,SectionOffset+rawSize);Int(b,h+36,unchecked((int)0xc0000040));
        h+=40;Put(b,h,Bytes(".hqdisp"));Int(b,h+8,screen.Length);Int(b,h+12,screenVA-0x400000);
        Int(b,h+16,screenRawSize);Int(b,h+20,screenOffset);Int(b,h+36,0x60000020);
        b[0x17e]=9;Int(b,0x190+4,BitConverter.ToInt32(b,0x190+4)+rawSize+screenRawSize);
        Int(b,0x190+8,BitConverter.ToInt32(b,0x190+8)+stateRawSize);
        Int(b,0x190+56,screenVA-0x400000+((screen.Length+4095)&~4095));Int(b,0x190+64,0);
        Branch(b,0x549838,0x94a438,awardEntry(0),0xe9);
        // v1.0 wrote format 9 with the original format 8 layout. Accept
        // both versions. New saves use the stock writer, with no seed or floor.
        b[0x592eee]=9;
        Array.Clear(b,0xab4c34,16);Put(b,0xab4c34,Bytes(ProfileFolder));
        Put(b,0xaa297c,Bytes("qol_memstr"));
        // Once a monster passes the native hover checks, show its tooltip this frame.
        Put(b,0x6130b1,new byte[]{0x90,0x90}); // skip the delay branch (jb 0xa13d2a)
        // Monster damage-number opacity is cubic in a 0..1 timer. Use the
        // stock +20/-20 float constants for a 50 ms fade in either direction.
        Int(b,0x61321c,0xebcf00);
        Int(b,0x613226,0xebd304);
        // Characters have their own hover timer and tooltip.
        Put(b,0x5886b1,new byte[]{0x90,0x90,0x90,0x90,0x90,0x90});
        // The dungeon camera updates the same projection used for drawing and picking.
        Branch(b,0x54e801,0x94f401,CodeVA+0xbc0,0xe8);
        b[0x54e806]=0x90;
        Branch(b,0x54ea1c,0x94f61c,CodeVA+0xbc2,0xe8);
        Branch(b,0x54e7d8,0x94f3d8,CodeVA+0xe87,0xe9);
        Branch(b,0x54e78f,0x94f38f,CodeVA+0xe80,0xe8);
        b[0x54e794]=b[0x54e795]=0x90;
        Branch(b,0x6131e7,0xa13de7,CodeVA+0xe82,0xe8);
        Branch(b,0x588826,0x989426,CodeVA+0xfb6,0xe8);
        // Keep the local ping input ready on each update, before testing the mouse.
        Put(b,0x45838b,new byte[]{0xc7,0x47,0x04,5,0,0,0,0x90,0x90,0x90});
        Branch(b,0x43439a,0x834f9a,CodeVA+0x400,0xe9);
        Branch(b,0x435532,0x836132,glowEntry(0),0xe9);
        Branch(b,0x4e7e4b,0x8e8a4b,CodeVA+0x404,0xe8);
        Branch(b,0x4e7eab,0x8e8aab,CodeVA+0x7ba,0xe8);
        Branch(b,0x4035bb,0x8041bb,CodeVA+0x526,0xe9);
        Branch(b,0x5b5160,0x9b5d60,CodeVA+0x540,0xe9);
        b[0x5b5165]=0x90;
        Branch(b,0x2f1309,0x6f1f09,CodeVA+0x5a8,0xe9);
        Branch(b,0x30b0f2,0x70bcf2,CodeVA+0x5cf,0xe9);
        Branch(b,0x30b390,0x70bf90,CodeVA+0x5e1,0xe9);
        Branch(b,0x30b456,0x70c056,CodeVA+0x5fc,0xe9);
        Branch(b,0x30b49c,0x70c09c,CodeVA+0x611,0xe9);
        Branch(b,0x30b0d7,0x70bcd7,CodeVA+0x621,0xe9);
        Branch(b,0x5b601c,0x9b6c1c,CodeVA+0x62d,0xe9);
        Branch(b,0x5b3766,0x9b4366,CodeVA+0x663,0xe9);
        Branch(b,0x5acd6e,0x9ad96e,CodeVA+0x67a,0xe9);
        b[0x5b8905]=0x30;
        Branch(b,0x5b8934,0x9b9534,CodeVA+0x697,0xe9);
        // Reuse the hand layout's pickup scale, cursor position and targeting boundary.
        Branch(b,0x5a43b2,0x9a4fb2,CodeVA+0xa8e,0xe8);
        Branch(b,0x5a456d,0x9a516d,CodeVA+0xab9,0xe9);
        b[0x5a4572]=0x90;
        // CardHandMouseInput has resolved the pressed, highlighted and dragged cards.
        Branch(b,0x5ae2cc,0x9aeecc,CodeVA+0x807,0xe9);
        // Redirect the original JE for disabled input. The enabled path falls through.
        Int(b,0x5adfe9,(CodeVA+0xa76)-0x9aebed);
        Branch(b,0x5ad9d5,0x9ae5d5,CodeVA+0xa82,0xe8);
        return b;
    }
    static string Game() {
        var steam=Registry.GetValue(@"HKEY_CURRENT_USER\Software\Valve\Steam","SteamPath",null) as string;
        if(steam!=null) {
            var libraries=new List<string>{steam};
            string list=Path.Combine(steam,"steamapps","libraryfolders.vdf");
            if(File.Exists(list)) foreach(Match m in Regex.Matches(File.ReadAllText(list),"\"path\"\\s+\"([^\"]+)\"")) libraries.Add(m.Groups[1].Value.Replace(@"\\",@"\"));
            foreach(string lib in libraries) {string dir=Path.Combine(lib,"steamapps","common","HELLCARD");if(File.Exists(Path.Combine(dir,"HELLCARD.exe")))return dir;}
        }
        throw new FileNotFoundException("找不到 Steam 版 Hellcard 安装目录。");
    }
    static void CopyProfile(string from,string to) {
        Directory.CreateDirectory(to);
        foreach(string p in Directory.GetDirectories(from)) {
            var info=new DirectoryInfo(p);
            if((info.Attributes&FileAttributes.ReparsePoint)!=0) throw new IOException("存档含重解析点，无法安全复制。");
            CopyProfile(p,Path.Combine(to,info.Name));
        }
        foreach(string p in Directory.GetFiles(from)) {
            if((File.GetAttributes(p)&FileAttributes.ReparsePoint)!=0)throw new IOException("存档含重解析点。");
            if(Path.GetExtension(p).Equals(".txt",StringComparison.OrdinalIgnoreCase) || Path.GetFileName(p)=="steam_autocloud.vdf")continue;
            File.Copy(p,Path.Combine(to,Path.GetFileName(p)));
        }
    }
    static void InitProfile(string root) {
        if(Directory.Exists(root)) {
            if(!File.Exists(Path.Combine(root,Marker)))throw new IOException("目标存档目录已存在，缺少本 Mod 标记。");
            return;
        }
        string stage=root+"."+Guid.NewGuid().ToString("N");
        string from=Path.Combine(Path.GetDirectoryName(root),"R2G_Hellcard");
        Directory.CreateDirectory(stage);
        if(Directory.Exists(from)) CopyProfile(from,stage);
        File.WriteAllText(Path.Combine(stage,Marker),string.Join(",",LegacyOptionOrder()));
        Directory.Move(stage,root);
    }
    static void Prepare(string dir,string profile) {
        byte[] original=File.ReadAllBytes(Path.Combine(dir,"HELLCARD.exe"));
        if(Hash(original)!=OriginalHash) throw new InvalidDataException("正式版文件与已验证版本不匹配。");
        InitProfile(profile);
        byte[] copy=Build(original);
        PrepareEffects(dir);
        string path=Path.Combine(dir,CopyName);
        if(File.Exists(path)) {
            if(Hash(File.ReadAllBytes(path))==Hash(copy)) return;
            string backup=path+".previous";
            if(File.Exists(backup)) File.Delete(backup);
            File.Move(path,backup);
        }
        string temp=path+"."+Guid.NewGuid().ToString("N")+".tmp";
        try { File.WriteAllBytes(temp,copy); File.Move(temp,path); }
        catch { if(File.Exists(temp)) File.Delete(temp); throw; }
    }
    static int Main(string[] args) {
        try {
            Console.Title="Hellcard QOL";
            bool prepareOnly=args.Contains("--prepare");
            using(var mutex=new Mutex(false,@"Local\HellcardQolPrepare")) {
                try {if(!mutex.WaitOne(0))throw new IOException("启动器正在运行。");} catch(AbandonedMutexException) {}
                if(Process.GetProcessesByName("HELLCARD").Length+Process.GetProcessesByName("Hellcard_QOL").Length>0)throw new IOException("请先退出正在运行的 Hellcard，再启动 Mod。");
                string dir=Game();string profile=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData),ProfileFolder);
                Prepare(dir,profile);
                Console.WriteLine("Hellcard QOL 已就绪。Mod 存档目录为 "+profile);
                if(!prepareOnly) {
                    var start=new ProcessStartInfo(Path.Combine(dir,CopyName)){WorkingDirectory=dir,UseShellExecute=false};
                    start.EnvironmentVariables["SteamAppId"]="1201540";start.EnvironmentVariables["SteamGameId"]="1201540";
                    Process.Start(start);
                }
            }
            return 0;
        } catch(Exception e) {
            Console.Error.WriteLine(e.Message);
            if(args.Length==0 && !Console.IsInputRedirected){Console.WriteLine("按回车键关闭。");Console.ReadLine();}
            return 1;
        }
    }
}
