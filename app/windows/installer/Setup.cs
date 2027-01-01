using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Reflection;
using System.Windows.Forms;

static class Setup
{
    [STAThread]
    static int Main(string[] args)
    {
        var folder = Common.Target();
        var updating = Common.Updating(args);
        Directory.SetCurrentDirectory(Path.GetTempPath());
        if (Common.Quiet(args)) return InstallQuietly(folder, updating);
        Application.EnableVisualStyles();
        var progress = new Progress(
            "Kolektaku",
            updating ? "Memperbarui Kolektaku…" : "Memasang Kolektaku…",
            show => Install(folder, updating, show));
        Application.Run(progress);
        if (progress.Problem != null)
        {
            MessageBox.Show(
                "Kolektaku belum terpasang.\n\n" + progress.Problem.Message,
                "Kolektaku", MessageBoxButtons.OK, MessageBoxIcon.Warning);
            return 1;
        }
        Process.Start(new ProcessStartInfo(Path.Combine(folder, Common.AppFile)) { WorkingDirectory = folder });
        return 0;
    }

    static int InstallQuietly(string folder, bool updating)
    {
        try
        {
            Install(folder, updating, share => { });
            return 0;
        }
        catch (Exception problem)
        {
            Console.Error.WriteLine(problem.Message);
            return 1;
        }
    }

    static void Install(string folder, bool updating, Action<double> show)
    {
        if (!Common.CloseApp(folder))
            throw new IOException("Kolektaku masih terbuka. Tutup dulu, lalu jalankan pemasang ini lagi.");
        var fresh = folder + ".baru";
        if (Directory.Exists(fresh)) Directory.Delete(fresh, true);
        List<string> names;
        long bytes;
        try
        {
            names = Unpack(fresh, show, out bytes);
        }
        catch (Exception)
        {
            if (Directory.Exists(fresh)) Directory.Delete(fresh, true);
            throw;
        }
        Common.RemoveListed(folder);
        foreach (var name in names)
        {
            var place = Path.Combine(folder, name);
            Directory.CreateDirectory(Path.GetDirectoryName(place));
            Common.Patiently(() => File.Delete(place));
            Common.Patiently(() => File.Move(Path.Combine(fresh, name), place));
        }
        File.WriteAllLines(Path.Combine(folder, Common.FileList), names);
        Directory.Delete(fresh, true);
        if (!updating) Common.AddShortcuts(folder);
        Common.Register(folder, bytes);
    }

    static List<string> Unpack(string folder, Action<double> show, out long bytes)
    {
        var names = new List<string>();
        var root = Path.GetFullPath(folder) + "\\";
        using (var packed = Assembly.GetExecutingAssembly().GetManifestResourceStream("isi.zip"))
        using (var zip = new ZipArchive(packed))
        {
            var files = zip.Entries.Where(entry => entry.Name.Length > 0).ToList();
            bytes = files.Sum(entry => entry.Length);
            long done = 0;
            foreach (var entry in files)
            {
                var name = entry.FullName.Replace('/', '\\');
                var place = Path.GetFullPath(Path.Combine(folder, name));
                if (!place.StartsWith(root, StringComparison.OrdinalIgnoreCase))
                    throw new InvalidDataException("Isi pemasang rusak.");
                Directory.CreateDirectory(Path.GetDirectoryName(place));
                entry.ExtractToFile(place, true);
                names.Add(name);
                done += entry.Length;
                show((double)done / bytes);
            }
        }
        return names;
    }
}
