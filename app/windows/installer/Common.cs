using System;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Threading;
using Microsoft.Win32;

static class Common
{
    public const string AppName = "Kolektaku";
    public const string AppFile = "kolektaku.exe";
    public const string UninstallerFile = "Copot Kolektaku.exe";
    public const string FileList = "pemasangan.txt";
    const string Registered = @"Software\Microsoft\Windows\CurrentVersion\Uninstall\Kolektaku";

    public static string Target()
    {
        var chosen = Environment.GetEnvironmentVariable("KOLEKTAKU_DIR");
        if (!string.IsNullOrEmpty(chosen)) return Path.GetFullPath(chosen);
        return Path.Combine(
            Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
            "Programs", AppName);
    }

    public static bool Quiet(string[] args)
    {
        return args.Contains("/senyap");
    }

    public static bool Updating(string[] args)
    {
        return args.Contains("/perbarui");
    }

    public static void Patiently(Action work)
    {
        for (var turn = 1; ; turn++)
        {
            try
            {
                work();
                return;
            }
            catch (Exception problem)
            {
                var locked = problem is IOException || problem is UnauthorizedAccessException;
                if (!locked || turn == 20) throw;
                Thread.Sleep(250);
            }
        }
    }

    static Process[] Running(string folder)
    {
        return Process.GetProcessesByName(Path.GetFileNameWithoutExtension(AppFile))
            .Where(one => RunsFrom(one, folder))
            .ToArray();
    }

    static bool RunsFrom(Process one, string folder)
    {
        try
        {
            var home = Path.GetDirectoryName(one.MainModule.FileName);
            return string.Equals(home, folder, StringComparison.OrdinalIgnoreCase);
        }
        catch (Exception)
        {
            return false;
        }
    }

    public static bool CloseApp(string folder)
    {
        foreach (var one in Running(folder)) one.CloseMainWindow();
        for (var turn = 0; turn < 40; turn++)
        {
            if (Running(folder).Length == 0) return true;
            Thread.Sleep(250);
        }
        return false;
    }

    static string[] Shortcuts()
    {
        return new[]
        {
            Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Programs), AppName + ".lnk"),
            Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory), AppName + ".lnk"),
        };
    }

    public static void AddShortcuts(string folder)
    {
        var kind = Type.GetTypeFromProgID("WScript.Shell");
        dynamic shell = Activator.CreateInstance(kind);
        foreach (var place in Shortcuts())
        {
            Directory.CreateDirectory(Path.GetDirectoryName(place));
            dynamic link = shell.CreateShortcut(place);
            link.TargetPath = Path.Combine(folder, AppFile);
            link.WorkingDirectory = folder;
            link.Description = AppName;
            link.Save();
        }
    }

    public static void RemoveShortcuts()
    {
        foreach (var place in Shortcuts()) File.Delete(place);
    }

    public static void Register(string folder, long bytes)
    {
        var version = Assembly.GetExecutingAssembly().GetName().Version.ToString(3);
        using (var key = Registry.CurrentUser.CreateSubKey(Registered))
        {
            key.SetValue("DisplayName", AppName);
            key.SetValue("DisplayVersion", version);
            key.SetValue("Publisher", "Noptzy");
            key.SetValue("DisplayIcon", Path.Combine(folder, AppFile));
            key.SetValue("InstallLocation", folder);
            key.SetValue("UninstallString", Quoted(Path.Combine(folder, UninstallerFile)));
            key.SetValue("QuietUninstallString", Quoted(Path.Combine(folder, UninstallerFile)) + " /senyap");
            key.SetValue("EstimatedSize", (int)(bytes / 1024), RegistryValueKind.DWord);
            key.SetValue("NoModify", 1, RegistryValueKind.DWord);
            key.SetValue("NoRepair", 1, RegistryValueKind.DWord);
        }
    }

    public static void Unregister()
    {
        Registry.CurrentUser.DeleteSubKeyTree(Registered, false);
    }

    public static string Quoted(string path)
    {
        return "\"" + path + "\"";
    }

    public static void RemoveListed(string folder)
    {
        var list = Path.Combine(folder, FileList);
        if (!File.Exists(list)) return;
        var root = folder.TrimEnd('\\') + "\\";
        foreach (var name in File.ReadAllLines(list))
        {
            var path = Path.GetFullPath(Path.Combine(folder, name));
            if (path.StartsWith(root, StringComparison.OrdinalIgnoreCase)) Patiently(() => File.Delete(path));
        }
        File.Delete(list);
        RemoveEmpty(folder);
    }

    static void RemoveEmpty(string folder)
    {
        foreach (var inner in Directory.GetDirectories(folder)) RemoveEmpty(inner);
        if (!Directory.EnumerateFileSystemEntries(folder).Any()) Directory.Delete(folder);
    }
}
