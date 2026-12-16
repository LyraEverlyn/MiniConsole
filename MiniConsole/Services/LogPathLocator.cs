using MiniConsole.Configuration;

namespace MiniConsole.Services
{
    public static class LogPathLocator
    {
        public static string? FindTriggerLogFile(AppSettings settings)
        {
            string appDataPath = Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData);

            return settings.TargetDataFolders
                .Select(folder => Path.Combine(appDataPath, folder, "data", "ss", "TriggerScript.log"))
                .Where(File.Exists)
                .OrderByDescending(File.GetLastWriteTimeUtc)
                .FirstOrDefault();
        }
    }
}
