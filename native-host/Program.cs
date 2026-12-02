using System;
using System.Diagnostics;
using System.IO;
using System.Text;
using System.Text.Json;

internal static class Program
{
    private const int MaxMessageLength = 1024 * 1024;

    private static int Main()
    {
        try
        {
            using Stream input = Console.OpenStandardInput();
            using Stream output = Console.OpenStandardOutput();

            byte[] header = ReadExact(input, 4);
            int length = BitConverter.ToInt32(header, 0);

            if (length < 1 || length > MaxMessageLength)
                throw new InvalidDataException("Invalid native message length.");

            byte[] payload = ReadExact(input, length);
            using JsonDocument document = JsonDocument.Parse(payload);

            if (!document.RootElement.TryGetProperty("url", out JsonElement urlElement))
                throw new InvalidDataException("Missing URL.");

            string url = urlElement.GetString() ?? "";

            if (!Uri.TryCreate(url, UriKind.Absolute, out Uri? uri) ||
                (uri.Scheme != Uri.UriSchemeHttp && uri.Scheme != Uri.UriSchemeHttps) ||
                !(uri.Host.Equals("youtube.com", StringComparison.OrdinalIgnoreCase) ||
                  uri.Host.Equals("www.youtube.com", StringComparison.OrdinalIgnoreCase) ||
                  uri.Host.Equals("m.youtube.com", StringComparison.OrdinalIgnoreCase) ||
                  uri.Host.Equals("youtu.be", StringComparison.OrdinalIgnoreCase)))
            {
                throw new InvalidDataException("Unsupported YouTube URL.");
            }
            string safeUrl = uri.AbsoluteUri;
            if (!System.Text.RegularExpressions.Regex.IsMatch(safeUrl, @"^[A-Za-z0-9\-._~:/?#\[\]@$&'()*+,;=]*(%[0-9A-Fa-f]{2}[A-Za-z0-9\-._~:/?#\[\]@$&'()*+,;=]*)*$"))
                throw new InvalidDataException("Unsupported YouTube URL.");

            string configPath = Environment.GetEnvironmentVariable("SENDYT_CONFIG_PATH")
                ?? Path.Combine(
                    Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
                    "sendYT2yt_dlp_native",
                    "config.json");

            if (!File.Exists(configPath))
                throw new FileNotFoundException("Native host configuration not found.", configPath);

            using JsonDocument config = JsonDocument.Parse(File.ReadAllText(configPath));
            string batPath = config.RootElement.GetProperty("batPath").GetString() ?? "";

            if (!File.Exists(batPath))
                throw new FileNotFoundException("Configured batch file not found.", batPath);

            BreakawayLauncher.Launch(batPath, safeUrl);

            SendResponse(output, new { ok = true });
            return 0;
        }
        catch (Exception ex)
        {
            try
            {
                using Stream output = Console.OpenStandardOutput();
                SendResponse(output, new { ok = false, error = ex.Message });
            }
            catch
            {
                // Never write diagnostic text to native messaging stdout.
            }

            return 1;
        }
    }

    private static byte[] ReadExact(Stream stream, int count)
    {
        byte[] buffer = new byte[count];
        int offset = 0;

        while (offset < count)
        {
            int read = stream.Read(buffer, offset, count - offset);
            if (read <= 0)
                throw new EndOfStreamException("Unexpected end of native messaging input.");

            offset += read;
        }

        return buffer;
    }

    private static void SendResponse(Stream output, object response)
    {
        byte[] json = Encoding.UTF8.GetBytes(JsonSerializer.Serialize(response));
        byte[] header = BitConverter.GetBytes(json.Length);

        output.Write(header, 0, header.Length);
        output.Write(json, 0, json.Length);
        output.Flush();
    }
}
