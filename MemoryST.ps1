& {
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) { Write-Host "`n  [!] ERROR: Open PowerShell as Administrator first, then paste the script!`n" -ForegroundColor Red; return }
$ErrorActionPreference = "Continue"
$OutputEncoding = [System.Text.Encoding]::UTF8
$SpeedTest = $true; $SurfaceScan = $true
$csharpCode = @'
using System;
using System.Text;
using System.Diagnostics;
using System.Globalization;
using System.Collections.Generic;
using System.Text.RegularExpressions;
using System.Runtime.InteropServices;
using Microsoft.Win32.SafeHandles;
public class DriveSummaryRow_V76 {
    public int DiskId { get; set; }
    public string Letters { get; set; }
    public string MediaCategory { get; set; }
    public string Model { get; set; }
    public string Firmware { get; set; }
    public double CapacityGB { get; set; }
    public string HealthStatus { get; set; }
    public int HealthPercent { get; set; }
    public string TempDisplay { get; set; }
    public string HoursDisplay { get; set; }
    public string ReadSpeedMBs { get; set; } public string WriteEstDisplay { get; set; } public string SiliconBadge { get; set; } public bool IsQlcNand { get; set; } public bool HasDramBuffer { get; set; }
    public string MaxLatencyMs { get; set; }
    public string BuyerGrade { get; set; }
    public string AlertBadge { get; set; }
    public List<string> Warnings { get; set; }
    public string FullReport { get; set; }
}
public class MemoryST_V76 {
    private const uint GENERIC_READ = 0x80000000; private const uint GENERIC_WRITE = 0x40000000;
    private const uint FILE_SHARE_READ_WRITE = 0x00000003;
    private const uint OPEN_EXISTING = 3;
    private const uint FILE_FLAG_OVERLAPPED = 0x40000000;
    private const uint ERROR_IO_PENDING = 997;
    private const uint IOCTL_STORAGE_QUERY_PROPERTY = 0x002D1400;
    private const uint IOCTL_STORAGE_PREDICT_FAILURE = 0x002D1100;
    private const uint IOCTL_ATA_PASS_THROUGH = 0x0004D02C;
    private const uint IOCTL_SCSI_PASS_THROUGH = 0x0004D004;
    private const uint IOCTL_SCSI_PASS_THROUGH_DIRECT = 0x0004D014;
    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Auto)]
    static extern SafeFileHandle CreateFile(string lpFileName, uint dwDesiredAccess, uint dwShareMode, IntPtr lpSecurityAttributes, uint dwCreationDisposition, uint dwFlagsAndAttributes, IntPtr hTemplateFile);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool DeviceIoControl(SafeFileHandle hDevice, uint dwIoControlCode, IntPtr lpInBuffer, int nInBufferSize, IntPtr lpOutBuffer, int nOutBufferSize, out uint lpBytesReturned, IntPtr lpOverlapped);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool ReadFile(SafeFileHandle hFile, IntPtr lpBuffer, uint nNumberOfBytesToRead, out uint lpNumberOfBytesRead, IntPtr lpOverlapped);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool ReadFile(SafeFileHandle hFile, IntPtr lpBuffer, uint nNumberOfBytesToRead, out uint lpNumberOfBytesRead, ref System.Threading.NativeOverlapped lpOverlapped);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool SetFilePointerEx(SafeFileHandle hFile, long liDistanceToMove, out long lpNewFilePointer, uint dwMoveMethod);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool GetOverlappedResult(SafeFileHandle hFile, ref System.Threading.NativeOverlapped lpOverlapped, out uint lpNumberOfBytesTransferred, bool bWait);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern IntPtr CreateEvent(IntPtr lpEventAttributes, bool bManualReset, bool bInitialState, string lpName);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool CloseHandle(IntPtr hObject); [DllImport("kernel32.dll", SetLastError = true)] static extern bool ResetEvent(IntPtr hEvent);
    [DllImport("kernel32.dll", SetLastError = true)] static extern uint WaitForSingleObject(IntPtr hHandle, uint dwMilliseconds); [DllImport("kernel32.dll", SetLastError = true)] static extern bool CancelIoEx(SafeFileHandle hFile, IntPtr lpOverlapped);
    class ThermalTracker {
        public int MaxT = -999, SumT = 0, Count = 0, StartT = -1, EndT = -1;
        public void Sample(SafeFileHandle h, bool isNvme) {
            int t = GetCurrentTemp(h, isNvme);
            if (t > 0 && t < 130) { if (StartT < 0) StartT = t; EndT = t; if (t > MaxT) MaxT = t; SumT += t; Count++; }
        }
    }
    static void ZeroMem(IntPtr ptr, int size) { for (int i = 0; i < size; i++) Marshal.WriteByte(ptr, i, 0); }
    static string ReadAscii(IntPtr ptr, int offset, int len) {
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < len; i++) { byte b = Marshal.ReadByte(ptr, offset + i); if (b >= 32 && b <= 126) sb.Append((char)b); }
        string res = sb.ToString().Trim(); return string.IsNullOrEmpty(res) ? "N/A" : res;
    }
    static string DecodeMfgDate(string model, string serial, string pciVen) {
        if (string.IsNullOrWhiteSpace(serial) || serial == "N/A" || serial.Length < 6) return "N/A";
        if (pciVen == "15B7" || pciVen == "1344" || pciVen == "1C5C" || Regex.IsMatch(model, @"^(WD|WDC|SanDisk|Crucial|Micron|SK\s*Hynix)", RegexOptions.IgnoreCase)) {
            var m = Regex.Match(serial, @"^(?<yy>0[8-9]|1[0-9]|2[0-9])(?<ww>0[1-9]|[1-4][0-9]|5[0-3])");
            if (m.Success) return $"20{m.Groups["yy"].Value}-W{m.Groups["ww"].Value}";
        }
        if ((pciVen == "144D" || model.IndexOf("Samsung", StringComparison.OrdinalIgnoreCase) >= 0) && serial.Length >= 11) {
            string yrs = "GHJKLMNRTWXYZABCDEF"; int yIdx = yrs.IndexOf(serial[7]);
            string mos = "123456789ABC"; int mIdx = mos.IndexOf(serial[8]);
            if (yIdx >= 0 && mIdx >= 0) return $"{2015 + yIdx}-{mIdx + 1:D2}";
        }
        if (model.IndexOf("Kingston", StringComparison.OrdinalIgnoreCase) >= 0) {
            var mk = Regex.Match(serial, @"-(?<yy>1[8-9]|2[0-9])(?<ww>0[1-9]|[1-4][0-9]|5[0-3])");
            if (mk.Success) return $"20{mk.Groups["yy"].Value}-W{mk.Groups["ww"].Value}";
        }
        if (Regex.IsMatch(model, @"^(Kioxia|Toshiba)", RegexOptions.IgnoreCase) && serial.Length >= 4) {
            int yrDigit = serial[1] - '0'; int moIdx = "123456789ABC".IndexOf(serial[2]);
            if (yrDigit >= 0 && yrDigit <= 9 && moIdx >= 0) return $"{(yrDigit >= 7 ? 2010 + yrDigit : 2020 + yrDigit)}-{moIdx + 1:D2}";
        }
        var mAlpha = Regex.Match(serial, @"^[A-Z]{2,4}(?<yy>1[8-9]|2[0-9])(?<ww>0[1-9]|[1-4][0-9]|5[0-3])");
        if (mAlpha.Success) return $"20{mAlpha.Groups["yy"].Value}-W{mAlpha.Groups["ww"].Value}";
        return "N/A";
    }
    public static DriveSummaryRow_V76 Inspect(int diskNum, string letters, string volInfo, double totalFreeGB, bool lowSpaceWarn, string busType, string winModel, long exactBytes, string pciHwId, int curSpd, int maxSpd, int curWid, int maxWid, bool globalTrim, bool runSpeedTest, bool runSurfaceScan, IntPtr wmiSmartPtr) {
        System.Threading.Thread.CurrentThread.CurrentCulture = CultureInfo.InvariantCulture;
        if (curSpd > 0 && (maxSpd == 0 || maxSpd > 6)) maxSpd = curSpd;
        if (curWid > 0 && (maxWid == 0 || maxWid > 16)) maxWid = curWid;
        double winSizeGB = exactBytes / 1000000000.0;
        var row = new DriveSummaryRow_V76 {
            DiskId = diskNum, Letters = letters, MediaCategory = busType, Model = winModel, Firmware = "N/A",
            CapacityGB = Math.Round(winSizeGB, 1), HealthStatus = "Unknown", HealthPercent = -1, TempDisplay = "N/A",
            HoursDisplay = "N/A", ReadSpeedMBs = runSpeedTest ? "Error" : "Skipped", WriteEstDisplay = runSpeedTest ? "N/A (HDD)" : "Skipped", SiliconBadge = "HDD/Bridge", MaxLatencyMs = runSurfaceScan ? "Error" : "Skipped",
            BuyerGrade = "A", AlertBadge = "OK", Warnings = new List<string>()
        };
        StringBuilder sb = new StringBuilder();
        var h = CreateFile(@"\\.\PhysicalDrive" + diskNum, GENERIC_READ | GENERIC_WRITE, FILE_SHARE_READ_WRITE, IntPtr.Zero, OPEN_EXISTING, 0, IntPtr.Zero); if (h.IsInvalid) h = CreateFile(@"\\.\PhysicalDrive" + diskNum, GENERIC_READ, FILE_SHARE_READ_WRITE, IntPtr.Zero, OPEN_EXISTING, 0, IntPtr.Zero); using (h) {
            if (h.IsInvalid) { row.HealthStatus = "Access Denied"; row.AlertBadge = "ERR"; row.BuyerGrade = "?"; sb.AppendLine($"[ERROR] PhysicalDrive{diskNum} Win32:{Marshal.GetLastWin32Error()}"); row.FullReport = sb.ToString(); return row; }
            string pciVen = "????", pciDev = "????";
            var mVen = Regex.Match(pciHwId ?? "", @"VEN_(?<id>[0-9A-Fa-f]{4})"); var mDev = Regex.Match(pciHwId ?? "", @"DEV_(?<id>[0-9A-Fa-f]{4})");
            if (mVen.Success) pciVen = mVen.Groups["id"].Value.ToUpper(); if (mDev.Success) pciDev = mDev.Groups["id"].Value.ToUpper();
            sb.AppendLine("==========================================================================");
            sb.AppendLine($" DRIVE #{diskNum} [{letters}] | Bus: {busType}"); if (!string.IsNullOrEmpty(volInfo)) sb.AppendLine($"Volumes / TRIM:      {volInfo} | OS TRIM: {(globalTrim ? "Active" : "DISABLED")}");
            sb.AppendLine("==========================================================================");
            int startTempC = -1; bool isNvme = false; long trueBytes = exactBytes;
            IntPtr nvmeId = QueryNvme(h, 1, 1, 0, 4096);
            if (nvmeId != IntPtr.Zero) {
                isNvme = true;
                try {
                    row.MediaCategory = "NVMe SSD"; row.Model = ReadAscii(nvmeId, 24, 40); row.Firmware = ReadAscii(nvmeId, 64, 8);
                    string serial = ReadAscii(nvmeId, 4, 20); ushort nvmeVid = (ushort)Marshal.ReadInt16(nvmeId, 0);
                    string mfgDate = DecodeMfgDate(row.Model, serial, pciVen);
                    string ieeeOui = $"{Marshal.ReadByte(nvmeId, 75):X2}-{Marshal.ReadByte(nvmeId, 74):X2}-{Marshal.ReadByte(nvmeId, 73):X2}";
                    uint verRaw = (uint)Marshal.ReadInt32(nvmeId, 80); string nvmeSpec = verRaw > 0 ? $"NVMe {(verRaw >> 16) & 0xFF}.{(verRaw >> 8) & 0xFF}" : "NVMe 1.x";
                    uint hmpreMB = (uint)Marshal.ReadInt32(nvmeId, 272) / 256;
                    byte mdtsVal = Marshal.ReadByte(nvmeId, 77); double mdtsKB = mdtsVal > 0 ? (Math.Pow(2, mdtsVal) * 4) : 0;
                    ushort rawWc = (ushort)Marshal.ReadInt16(nvmeId, 266); ushort rawCc = (ushort)Marshal.ReadInt16(nvmeId, 268);
                    string thrStr = (rawWc > 0 && rawCc > 0) ? $"Warn {rawWc - 273}C / Crit {rawCc - 273}C" : "N/A";
                    int safePs = Math.Min((int)Marshal.ReadByte(nvmeId, 263), 31); uint exitLatUs = (uint)Marshal.ReadInt32(nvmeId, 2048 + (safePs * 32) + 8);
                    int mpOff = Marshal.ReadInt16(nvmeId, 2048) > 0 ? 2048 : 2080; ushort maxMp = (ushort)Marshal.ReadInt16(nvmeId, mpOff); double maxWatts = (Marshal.ReadByte(nvmeId, mpOff + 3) & 1) == 1 ? maxMp * 0.0001 : maxMp * 0.01;
                    string pwrStr = maxWatts > 0.001 ? $"{maxWatts:F2}W" : "N/A"; int sectorBytes = 512;
                    string sanStr = "Not Supported";
                    if (verRaw >= 0x00010300 && (Marshal.ReadInt32(nvmeId, 328) & 0x07) != 0) {
                        IntPtr sanLog = QueryNvme(h, 2, 0x81, 0, 512);
                        if (sanLog != IntPtr.Zero) {
                            try {
                                if (IsZero(sanLog, 0, 16)) sanStr = "Supported (Clean / 0)";
                                else {
                                    ushort sstat = (ushort)Marshal.ReadInt16(sanLog, 2); int st = sstat & 0x07; bool erased = (sstat & 0x100) != 0;
                                    if (st == 3) { sanStr = "Sanitize FAILED (Error)"; row.Warnings.Add("SANITIZE FAILED: Drive controller reported a failed hardware sanitize!"); }
                                    else if (st == 2) { int pct = ((ushort)Marshal.ReadInt16(sanLog, 0) * 100) / 65535; sanStr = $"Sanitizing in progress ({pct}%)"; }
                                    else sanStr = st == 0 ? "Never Sanitized (0)" : (st == 1 ? (erased ? "Sanitized (Global Erased)" : "Sanitized Previously") : $"Status 0x{sstat:X4}");
                                }
                            } finally { Marshal.FreeHGlobal(sanLog); }
                        } else sanStr = "Supported (No Log)";
                    }
                    IntPtr ns = QueryNvme(h, 1, 0, 1, 4096);
                    if (ns != IntPtr.Zero) {
                        try {
                            ulong nsze = (ulong)Marshal.ReadInt64(ns, 0); int lbaIdx = Marshal.ReadByte(ns, 26) & 0x0F;
                            uint lbaFmt = (uint)Marshal.ReadInt32(ns, 128 + lbaIdx * 4); int lbads = (int)((lbaFmt >> 16) & 0xFF);
                            if (lbads >= 9 && lbads <= 16) { sectorBytes = 1 << lbads; if (nsze > 0) { trueBytes = (long)(nsze * (ulong)sectorBytes); row.CapacityGB = Math.Round(trueBytes / 1000000000.0, 1); } }
                        } finally { Marshal.FreeHGlobal(ns); }
                    }
                    IntPtr smart = QueryNvme(h, 2, 0x02, 0, 512);
                    try {
                        List<string> sigs = FindAllSignatures(nvmeId, 256, 4096);
                        string ctrl = DeduceController(pciVen, pciDev, sigs); string nand = DeduceNand(pciVen, sigs, smart, row.CapacityGB, row);
                        RunAntiFakeChecks(row, row.Model, serial, row.CapacityGB, pciVen, nvmeVid, ieeeOui);
                        if (curSpd > 0 && curWid > 0 && (curSpd < maxSpd || curWid < maxWid)) row.Warnings.Add($"PCIe bottleneck: Gen{curSpd} x{curWid} instead of Gen{maxSpd} x{maxWid} (check M.2 slot / power plan)!");
                        string linkStr = (curSpd > 0 && curWid > 0) ? $"PCIe Gen{curSpd} x{curWid} (Max: Gen{maxSpd} x{maxWid})" : "PCIe N/A";
                        sb.AppendLine($"Model / Firmware:    {row.Model} | FW: {row.Firmware} | S/N: {serial}");
                        sb.AppendLine($"Mfg Date / Wipe:     {mfgDate} | Sanitize Log: {sanStr}");
                        sb.AppendLine($"Protocol / Format:   {nvmeSpec} | Sector: {sectorBytes}B | Max Power: {pwrStr} | {linkStr}");
                        sb.AppendLine($"PCI / IEEE OUI:      VEN_{pciVen}&DEV_{pciDev} (VID:0x{nvmeVid:X4}) | OUI: {ieeeOui} | Real Cap: {row.CapacityGB:F1} GB");
                        sb.AppendLine($"Buffer / Limits:     {(hmpreMB > 0 ? $"HMB {hmpreMB} MB" : "DRAM / No HMB")} | MDTS {mdtsKB} KB | Throttle: {thrStr}");
                        sb.AppendLine($"Deep Sleep (APST):   PS0..PS{safePs} | Exit PS{safePs} latency = {exitLatUs / 1000.0:F1} ms ({exitLatUs} us)");
                        string tier = EvaluateSiliconTier(ctrl, nand, hmpreMB, mdtsKB, sigs, nvmeVid, (ushort)Marshal.ReadInt16(nvmeId, 2), row); string fwArch = DecodeFwArchitecture(row.Firmware); row.IsQlcNand = nand.Contains("QLC"); row.HasDramBuffer = ctrl.Contains("DRAM") && hmpreMB == 0; row.SiliconBadge = tier.Contains("Tier 1") ? "Tier1(DRAM+TLC)" : (tier.Contains("Tier 2") ? "Tier2(HMB+TLC)" : (tier.Contains("Tier 4") ? "Tier4(QLC!)" : "Tier3(4ch-TLC)")); sb.AppendLine($"Controller:          {ctrl}"); if (!string.IsNullOrEmpty(fwArch)) sb.AppendLine($"FW Architecture:     {fwArch}"); sb.AppendLine($"NAND Flash:          {nand}"); string retailVer = VerifyRetailModelSpec(row.Model, pciVen, nvmeVid, ctrl, nand, hmpreMB, row); sb.AppendLine($"Silicon Quality:     {tier}"); sb.AppendLine($"Retail Verification: {retailVer}");
                        long repHours = -1;
                        if (smart != IntPtr.Zero) {
                            byte critWarn = Marshal.ReadByte(smart, 0); ushort rawTemp = (ushort)Marshal.ReadInt16(smart, 1);
                            if (rawTemp == 0 || rawTemp == 273 || rawTemp == 0xFFFF || (rawTemp - 273) < -35 || (rawTemp - 273) > 130) rawTemp = (ushort)Marshal.ReadInt16(smart, 200);
                            int tempC = rawTemp - 273; byte spare = Marshal.ReadByte(smart, 3); byte spareThr = Marshal.ReadByte(smart, 4); byte used = Marshal.ReadByte(smart, 5);
                            decimal readGB = Math.Round(ReadUInt128AsDecimal(smart, 32) * 0.000512m, 0); decimal writeGB = Math.Round(ReadUInt128AsDecimal(smart, 48) * 0.000512m, 0);
                            decimal cycles = ReadUInt128AsDecimal(smart, 112); decimal hours = ReadUInt128AsDecimal(smart, 128);
                            decimal unsafeOff = ReadUInt128AsDecimal(smart, 144); decimal mediaErr = ReadUInt128AsDecimal(smart, 160);
                            uint rawWt = (uint)Marshal.ReadInt32(smart, 192); uint rawCt = (uint)Marshal.ReadInt32(smart, 196);
                            uint warnTempMin = (rawWt == uint.MaxValue) ? 0 : rawWt; uint critTempMin = (rawCt == uint.MaxValue) ? 0 : rawCt;
                            string sensors = ReadNvmeTempSensors(smart); repHours = (hours >= 0 && hours <= long.MaxValue) ? (long)hours : -1; int health = Math.Max(0, 100 - (int)used);
                            row.HealthPercent = health; row.HealthStatus = (mediaErr > 0 || critWarn > 0) ? $"ALERT ({health}%)" : (health > 20 ? $"Good ({health}%)" : $"Wear ({health}%)");
                            if (rawTemp > 273 && tempC > 0 && tempC < 130) { startTempC = tempC; row.TempDisplay = $"{tempC} C"; }
                            row.HoursDisplay = hours > 150000 ? $"{Math.Round(hours / 60m, 0)} h*" : $"{hours} h";
                            if (critWarn > 0) { string cwDesc = ((critWarn & 1) != 0 ? "SpareLow " : "") + ((critWarn & 2) != 0 ? "TempCrit " : "") + ((critWarn & 4) != 0 ? "Degraded " : "") + ((critWarn & 8) != 0 ? "ReadOnly " : "") + ((critWarn & 16) != 0 ? "CacheFail" : ""); row.Warnings.Add($"CRITICAL WARNING (0x{critWarn:X2}): {cwDesc.Trim()}!"); row.BuyerGrade = "F"; }
                            int warnIdleThr = (rawWc > 273 && (rawWc - 273) >= 75) ? Math.Min(75, rawWc - 273 - 5) : 75;
                            if (startTempC >= warnIdleThr) row.Warnings.Add($"High SSD temperature before test: {startTempC} C (Throttle limit: {thrStr})");
                            if (mediaErr > 0) { row.Warnings.Add($"CRITICAL: Hardware Media Errors = {mediaErr}"); row.BuyerGrade = "F"; }
                            if (hours <= 2 && (writeGB > 1500 || cycles > 100)) row.Warnings.Add($"SUSPICIOUS USAGE: {hours}h logged, but {writeGB}GB written / {cycles} boots!");
                            sb.AppendLine("--------------------------------------------------------------------------");
                            sb.AppendLine($"S.M.A.R.T. Health:   {BuildBar(health)} {row.HealthStatus} | Spare: {spare}% (Thr:{spareThr}%) | CritFlag: 0x{critWarn:X2}");
                            sb.AppendLine($"Thermal Sensors:     Composite: {row.TempDisplay}{sensors} | Throttle Time: {warnTempMin}m / {critTempMin}m");
                            double daysUsed = Math.Max(1.0, (double)hours / 24.0); double gbPerDay = (double)writeGB / daysUsed; string lifeEst = (used > 0 && used < 100 && hours > 24) ? $" | Est. Left: ~{Math.Min(25.0, (daysUsed * (100 - used) / (double)used) / 365.0):F1} yrs (@ {gbPerDay:F1} GB/day)" : ""; string rwRatio = writeGB > 10 ? $" | R/W: {(readGB / writeGB):F1}x" : ""; sb.AppendLine($"Usage / Endurance:   {hours} h | Boots: {cycles} (Unsafe: {unsafeOff}) | Written: ~{writeGB} GB | Read: ~{readGB} GB | MediaErr: {mediaErr}{rwRatio}{lifeEst}");
                        }
                        if ((Marshal.ReadByte(nvmeId, 256) & 0x10) != 0) DeepAntiRefurbCheck(h, true, repHours, row, sb);
                    } finally { if (smart != IntPtr.Zero) Marshal.FreeHGlobal(smart); }
                } finally { Marshal.FreeHGlobal(nvmeId); }
            } else {
                IntPtr ataId = QueryAtaCommand(h, 0xEC, 0, 0, 0); if (ataId == IntPtr.Zero) ataId = QuerySatCommand(h, 0xEC, 0, 0, 0); if (ataId == IntPtr.Zero) ataId = QuerySat12Command(h, 0xEC, 0, 0, 0);
                bool isSsd = false;
                if (ataId != IntPtr.Zero) {
                    try {
                        row.Model = ReadAtaString(ataId, 54, 40); row.Firmware = ReadAtaString(ataId, 46, 8); string serial = ReadAtaString(ataId, 20, 20);
                        string mfgDate = DecodeMfgDate(row.Model, serial, pciVen);
                        ushort rpm = (ushort)Marshal.ReadInt16(ataId, 217 * 2); bool hasTrimBit = ((ushort)Marshal.ReadInt16(ataId, 169 * 2) & 0x01) != 0; isSsd = (rpm == 1) || (rpm == 0 && hasTrimBit); string rpmStr = (rpm > 1000 && rpm < 20000) ? $" ({rpm} RPM)" : "";
                        row.MediaCategory = isSsd ? (busType == "USB" ? "USB-SSD" : "SATA SSD") : (busType == "USB" ? "USB-HDD" : "SATA HDD");
                        ulong lba48 = (ulong)Marshal.ReadInt64(ataId, 100 * 2); if (lba48 > 0) { trueBytes = (long)(lba48 * 512UL); row.CapacityGB = Math.Round(trueBytes / 1000000000.0, 1); }
                        ushort sataCap = (ushort)Marshal.ReadInt16(ataId, 76 * 2); ushort sataCur = (ushort)Marshal.ReadInt16(ataId, 77 * 2); int curGen = (sataCur >> 1) & 0x07;
                        bool validSata = (sataCap != 0 && sataCap != 0xFFFF);
                        string maxSata = validSata ? ((sataCap & 0x08) != 0 ? "SATA 6.0 Gbps" : ((sataCap & 0x04) != 0 ? "SATA 3.0 Gbps" : "SATA 1.5 Gbps")) : "Legacy/Bridge";
                        string curSata = !validSata ? "USB/Bridge" : (curGen == 3 ? "SATA 6.0 Gbps" : (curGen == 2 ? "SATA 3.0 Gbps" : (curGen == 1 ? "SATA 1.5 Gbps" : "USB/Bridge")));
                        int ncqDepth = ((ushort)Marshal.ReadInt16(ataId, 75 * 2) & 0x1F) + 1; bool hasTrim = ((ushort)Marshal.ReadInt16(ataId, 169 * 2) & 0x01) != 0; bool hasRzat = ((ushort)Marshal.ReadInt16(ataId, 69 * 2) & 0x0020) != 0;
                        ushort secWord = (ushort)Marshal.ReadInt16(ataId, 128 * 2); string secErase = ((secWord & 0x04) != 0 ? "[ATA Locked] " : "") + ((secWord & 0x20) != 0 ? "Enhanced Erase Supported" : "Standard Erase");
                        if (isSsd && validSata && sataCur != 0xFFFF && curGen > 0 && curGen < 3 && (sataCap & 0x08) != 0) row.Warnings.Add($"SATA LINK BOTTLENECK: Running at {curSata} instead of {maxSata}!");
                        RunAntiFakeChecks(row, row.Model, serial, row.CapacityGB, pciVen, 0, "");
                        sb.AppendLine($"Model / Firmware:    {row.Model} | FW: {row.Firmware} | S/N: {serial} (Mfg: {mfgDate})");
                        sb.AppendLine($"Media / Capacity:    {row.MediaCategory}{rpmStr} | {row.CapacityGB:F1} GB | {secErase}");
                        sb.AppendLine($"Interface / Feats:   {curSata} (Max: {maxSata}) | NCQ: {ncqDepth} | TRIM: {(hasTrim ? (hasRzat ? "Yes (RZAT)" : "Yes") : "No")}"); if (isSsd) { List<string> aSigs = FindAllSignatures(ataId, 256, 512); string aj = string.Join(" ", aSigs); string sCtrl = aj.Contains("PS3111") || aj.Contains("SBFM") ? "Phison PS3111-S11 (SATA DRAM-less)" : (aj.Contains("SM2258") ? "Silicon Motion SM2258 (SATA DRAM)" : (aj.Contains("SM2259") ? "Silicon Motion SM2259XT (SATA DRAM-less)" : (aj.Contains("MAS0902") || aj.Contains("MAS1102") ? "Maxio MAS0902/1102 (SATA DRAM-less)" : (aj.Contains("RTS5732") || aj.Contains("RTS5733") ? "Realtek RTS5732/5733 (SATA)" : (aj.Contains("YS9082") ? "Yeestor YS9082 (SATA DRAM-less)" : ""))))); if (!string.IsNullOrEmpty(sCtrl)) { row.SiliconBadge = sCtrl.Contains("DRAM)") ? "SATA(DRAM+TLC)" : "SATA(DRAM-less)"; sb.AppendLine($"SATA Controller:     {sCtrl}"); } else row.SiliconBadge = "SATA SSD"; }
                    } finally { Marshal.FreeHGlobal(ataId); }
                } else { sb.AppendLine($"Model (Windows):     {winModel} (~{winSizeGB:F1} GB)"); sb.AppendLine("Channel Status:      Direct ATA/NVMe blocked by bridge/RAID; checking WMI..."); }
                IntPtr ataSmart = QueryAtaCommand(h, 0xB0, 0xD0, 0, 0xC24F); if (ataSmart == IntPtr.Zero) ataSmart = QuerySatCommand(h, 0xB0, 0xD0, 0, 0xC24F);
                if (ataSmart == IntPtr.Zero) ataSmart = QuerySat12Command(h, 0xB0, 0xD0, 0, 0xC24F); if (ataSmart == IntPtr.Zero) ataSmart = QueryPredictFailure(h);
                if (ataSmart != IntPtr.Zero) { try { long repH = ParseAtaSmart(ataSmart, isSsd, row, sb, out startTempC); DeepAntiRefurbCheck(h, false, repH, row, sb); } finally { Marshal.FreeHGlobal(ataSmart); } }
                else if (wmiSmartPtr != IntPtr.Zero && !IsZero(wmiSmartPtr, 2, 360)) { sb.AppendLine("S.M.A.R.T. Source:   Windows Kernel WMI Fallback Buffer"); ParseAtaSmart(wmiSmartPtr, isSsd, row, sb, out startTempC); }
                else { row.HealthStatus = "Bridge Locked"; sb.AppendLine("S.M.A.R.T.:          Completely blocked by USB bridge / RAID / VMD."); }
            }
            bool isSolidState = isNvme || row.MediaCategory.Contains("SSD");
            if (isSolidState && !globalTrim) row.Warnings.Add("OS TRIM is disabled (DisableDeleteNotify=1)"); if (isSolidState && lowSpaceWarn) row.Warnings.Add("LOW FREE SPACE (>=85% full): Dynamic SLC cache choked - write speed may drop!");
            var therm = new ThermalTracker();
            if (startTempC > 0) { therm.StartT = startTempC; therm.MaxT = startTempC; therm.EndT = startTempC; therm.SumT = startTempC; therm.Count = 1; }
            if (runSpeedTest && trueBytes >= 1000000000L) RunStandardBench(diskNum, h, isNvme, isSolidState, trueBytes, totalFreeGB, therm, row, sb);
            if (runSurfaceScan && trueBytes >= 2000000000L) RunSurfaceLatencyProbe(h, isNvme, isSolidState, trueBytes, therm, row, sb);
            if ((runSpeedTest || runSurfaceScan) && therm.Count >= 1) ReportThermalStats(therm, isSolidState, row, sb);
            FinalizeBuyerGrade(row);
            if (row.Warnings.Count > 0) { row.AlertBadge = $"WARN({row.Warnings.Count})"; foreach (var w in row.Warnings) sb.AppendLine($"[!] WARNING: {w}"); }
            sb.AppendLine($"FINAL BUYER GRADE:   [ Grade {row.BuyerGrade} ]"); sb.AppendLine("==========================================================================\n");
        }
        row.FullReport = sb.ToString(); return row;
    }
    static string ReadNvmeTempSensors(IntPtr smart) {
        StringBuilder ts = new StringBuilder();
        for (int idx = 0; idx < 4; idx++) { ushort raw = (ushort)Marshal.ReadInt16(smart, 200 + (idx * 2)); if (raw > 273 && raw != 0xFFFF) { int c = raw - 273; if (c > 0 && c < 130) ts.Append($" | S{idx + 1}:{c}C"); } }
        return ts.ToString();
    }
    static int GetCurrentTemp(SafeFileHandle h, bool isNvme) {
        if (isNvme) {
            IntPtr s = QueryNvme(h, 2, 0x02, 0, 512);
            if (s != IntPtr.Zero) {
                try {
                    ushort rt = (ushort)Marshal.ReadInt16(s, 1); int tc = (rt > 273 && rt != 0xFFFF) ? (rt - 273) : -1;
                    for (int idx = 0; idx < 2; idx++) { ushort sr = (ushort)Marshal.ReadInt16(s, 200 + idx * 2); if (sr > 273 && sr != 0xFFFF) { int sc = sr - 273; if (sc > tc && sc < 130) tc = sc; } }
                    return (tc > 0 && tc < 130) ? tc : -1;
                } finally { Marshal.FreeHGlobal(s); }
            }
        } else {
            IntPtr s = QueryAtaCommand(h, 0xB0, 0xD0, 0, 0xC24F); if (s == IntPtr.Zero) s = QuerySatCommand(h, 0xB0, 0xD0, 0, 0xC24F);
            if (s == IntPtr.Zero) s = QuerySat12Command(h, 0xB0, 0xD0, 0, 0xC24F); if (s == IntPtr.Zero) s = QueryPredictFailure(h);
            if (s != IntPtr.Zero) { try { for (int i = 2; i <= 362; i += 12) { byte id = Marshal.ReadByte(s, i); if (id == 0xC2 || id == 0xBE) { byte cv = Marshal.ReadByte(s, i + 3); byte tr = Marshal.ReadByte(s, i + 5); if (tr == 0) tr = Marshal.ReadByte(s, i + 6); if (tr > 75 && cv >= 45 && cv <= 85) tr = (byte)(100 - cv); if (tr > 0 && tr < 105) return tr; } } } finally { Marshal.FreeHGlobal(s); } }
        }
        return -1;
    }
    static double MeasureZoneMBs(SafeFileHandle h, IntPtr buf, long offset, int chunkSize, double secLimit) {
        long np; if (!SetFilePointerEx(h, offset, out np, 0)) return 0;
        uint warm; ReadFile(h, buf, (uint)chunkSize, out warm, IntPtr.Zero); ReadFile(h, buf, (uint)chunkSize, out warm, IntPtr.Zero);
        Stopwatch sw = Stopwatch.StartNew(); long bytes = 0; uint r; int errs = 0;
        while (sw.Elapsed.TotalSeconds < secLimit) {
            if (!ReadFile(h, buf, (uint)chunkSize, out r, IntPtr.Zero) || r == 0) { if (++errs >= 3) break; continue; }
            bytes += r;
        }
        sw.Stop(); return sw.Elapsed.TotalSeconds > 0.001 ? (bytes / 1048576.0) / sw.Elapsed.TotalSeconds : 0;
    }
    static double RunQueueBench(int diskNum, long baseOffset, long maxOffset, int blockSize, int qDepth, bool random, double secLimit, out long totalOps, out double elapsedSec) {
        totalOps = 0; elapsedSec = 0.001;
        using (var hAsync = CreateFile(@"\\.\PhysicalDrive" + diskNum, GENERIC_READ, FILE_SHARE_READ_WRITE, IntPtr.Zero, OPEN_EXISTING, 0x60000000, IntPtr.Zero)) {
            if (hAsync.IsInvalid) return 0;
            IntPtr[] rawBufs = new IntPtr[qDepth]; IntPtr[] bufs = new IntPtr[qDepth]; IntPtr[] events = new IntPtr[qDepth];
            var ovs = new System.Threading.NativeOverlapped[qDepth]; var ovPin = GCHandle.Alloc(ovs, GCHandleType.Pinned); bool[] active = new bool[qDepth];
            for (int i = 0; i < qDepth; i++) { rawBufs[i] = Marshal.AllocHGlobal(blockSize + 4096); bufs[i] = new IntPtr((rawBufs[i].ToInt64() + 4095L) & ~4095L); events[i] = CreateEvent(IntPtr.Zero, true, false, null); }
            try {
                ulong rng = 0x9E3779B97F4A7C15UL; long curOff = baseOffset;
                Stopwatch sw = Stopwatch.StartNew();
                while (sw.Elapsed.TotalSeconds < secLimit) {
                    for (int i = 0; i < qDepth; i++) {
                        if (!active[i]) {
                            long off;
                            if (random) { rng ^= rng << 13; rng ^= rng >> 7; rng ^= rng << 17; off = ((long)(rng % (ulong)Math.Max(1L, maxOffset / 4096L))) * 4096L; }
                            else { off = curOff; curOff += blockSize; if (curOff >= maxOffset) curOff = baseOffset; }
                            if (events[i] != IntPtr.Zero) ResetEvent(events[i]); ovs[i] = new System.Threading.NativeOverlapped { OffsetLow = unchecked((int)((ulong)off & 0xFFFFFFFFUL)), OffsetHigh = unchecked((int)((ulong)off >> 32)), EventHandle = events[i] };
                            uint r; bool ok = ReadFile(hAsync, bufs[i], (uint)blockSize, out r, ref ovs[i]);
                            if (ok || Marshal.GetLastWin32Error() == ERROR_IO_PENDING) active[i] = true;
                        }
                    }
                    bool anyActive = false; int done = 0; for (int i = 0; i < qDepth; i++) { if (active[i]) { anyActive = true; uint tr; if (GetOverlappedResult(hAsync, ref ovs[i], out tr, false)) { if (tr > 0) totalOps++; active[i] = false; done++; } else { int err = Marshal.GetLastWin32Error(); if (err != 996 && err != 997) active[i] = false; } } } if (!anyActive) break; if (done == 0) System.Threading.Thread.SpinWait(50);
                }
                sw.Stop(); elapsedSec = Math.Max(0.001, sw.Elapsed.TotalSeconds);
                return (totalOps * (double)blockSize / 1048576.0) / elapsedSec;
            } finally {
                CancelIoEx(hAsync, IntPtr.Zero);
                bool allDone = true; for (int i = 0; i < qDepth; i++) { bool okFree = !active[i] || (events[i] != IntPtr.Zero && WaitForSingleObject(events[i], 2500) == 0); if (events[i] != IntPtr.Zero) CloseHandle(events[i]); if (okFree) { if (rawBufs[i] != IntPtr.Zero) Marshal.FreeHGlobal(rawBufs[i]); } else allDone = false; } if (allDone && ovPin.IsAllocated) ovPin.Free();
            }
        }
    }
    static long FindCleanZoneOffset(SafeFileHandle h, IntPtr buf, long maxOffset, out int freePct) {
        freePct = 0; if (maxOffset <= 67108864L) return 0;
        long bestClean = -1; int emptyHits = 0;
        for (int i = 0; i < 16; i++) {
            double pct = 0.05 + (i * (0.91 / 15.0));
            long off = ((long)(maxOffset * pct)) & ~65535L;
            long np; uint r;
            if (SetFilePointerEx(h, off, out np, 0) && ReadFile(h, buf, 65536, out r, IntPtr.Zero) && r == 65536) {
                bool isEmpty = true;
                for (int k = 0; k < 65536; k += 4096) { long v = Marshal.ReadInt64(buf, k); if (v != 0 && v != -1L) { isEmpty = false; break; } }
                if (isEmpty) { emptyHits++; bestClean = off; }
            }
        }
        freePct = (emptyHits * 100) / 16;
        return (bestClean > 0 && emptyHits < 15) ? bestClean : (((long)(maxOffset * 0.95)) & ~65535L);
    }
    static void RunStandardBench(int diskNum, SafeFileHandle h, bool isNvme, bool isSolid, long exactBytes, double freeGB, ThermalTracker therm, DriveSummaryRow_V76 row, StringBuilder sb) {
        const int chunkSize = 1048576;
        long maxOffset = Math.Max(0, (exactBytes - 67108864L) & ~65535L);
        long z15Off = ((long)(maxOffset * 0.15)) & ~65535L;
        long z50Off = ((long)(maxOffset * 0.50)) & ~65535L;
        IntPtr rawBuf = Marshal.AllocHGlobal(chunkSize + 4096);
        try {
            IntPtr buf = new IntPtr((rawBuf.ToInt64() + 4095L) & ~4095L);
            int freePct; long cleanOff = FindCleanZoneOffset(h, buf, maxOffset, out freePct);
            int cleanPct = (int)Math.Round((cleanOff * 100.0) / Math.Max(1L, maxOffset));
            double z15 = maxOffset > 67108864L ? MeasureZoneMBs(h, buf, z15Off, chunkSize, 1.0) : 0;
            double z50 = maxOffset > 67108864L ? MeasureZoneMBs(h, buf, z50Off, chunkSize, 1.0) : z15;
            double zClean = maxOffset > 67108864L ? MeasureZoneMBs(h, buf, cleanOff, chunkSize, 1.0) : z50; double z95 = maxOffset > 67108864L ? MeasureZoneMBs(h, buf, ((long)(maxOffset * 0.95)) & ~65535L, chunkSize, 1.0) : zClean; double seqQ1 = Math.Max(Math.Max(z15, z50), Math.Max(zClean, z95));
            therm.Sample(h, isNvme);
            long oTmp; double sTmp; double p128kQ16 = 0, p512kQ8 = 0, p1mQ4 = 0;
            if (isNvme && maxOffset > 67108864L) {
                p128kQ16 = Math.Max(RunQueueBench(diskNum, z15Off, maxOffset, 131072, 16, false, 1.0, out oTmp, out sTmp), RunQueueBench(diskNum, cleanOff, maxOffset, 131072, 16, false, 1.0, out oTmp, out sTmp));
                therm.Sample(h, isNvme);
                p512kQ8 = Math.Max(RunQueueBench(diskNum, z15Off, maxOffset, 524288, 8, false, 1.0, out oTmp, out sTmp), RunQueueBench(diskNum, cleanOff, maxOffset, 524288, 8, false, 1.0, out oTmp, out sTmp));
                therm.Sample(h, isNvme);
                p1mQ4 = Math.Max(RunQueueBench(diskNum, z50Off, maxOffset, 1048576, 4, false, 1.0, out oTmp, out sTmp), RunQueueBench(diskNum, cleanOff, maxOffset, 1048576, 4, false, 1.0, out oTmp, out sTmp));
                therm.Sample(h, isNvme);
            }
            double peakSeq = seqQ1; string bestProf = "1M Q1";
            if (p128kQ16 > peakSeq) { peakSeq = p128kQ16; bestProf = "128K Q16"; }
            if (p512kQ8 > peakSeq) { peakSeq = p512kQ8; bestProf = "512K Q8"; }
            if (p1mQ4 > peakSeq) { peakSeq = p1mQ4; bestProf = "1M Q4"; }
            if (peakSeq > 350.0) row.Warnings.RemoveAll(w => w.StartsWith("SATA LINK BOTTLENECK"));
            else if (peakSeq > 180.0) row.Warnings.RemoveAll(w => w.Contains("SATA 1.5 Gbps"));
            long opsQ32 = 0; double secQ32 = 0.001;
            double rndQ32 = (isNvme && maxOffset >= 65536L) ? RunQueueBench(diskNum, 1048576L, maxOffset, 4096, 32, true, 2.5, out opsQ32, out secQ32) : 0;
            therm.Sample(h, isNvme);
            ulong rng = 0x9E3779B97F4A7C15UL; long rndOps = 0, empty4k = 0; uint r4k;
            Stopwatch swRnd = Stopwatch.StartNew();
            while (maxOffset >= 65536L) {
                if ((rndOps & 63) == 0 && swRnd.Elapsed.TotalSeconds >= 2.5) break;
                rng ^= rng << 13; rng ^= rng >> 7; rng ^= rng << 17;
                long rndOff = ((long)(rng % (ulong)(maxOffset / 4096L))) * 4096L;
                long np; SetFilePointerEx(h, rndOff, out np, 0);
                if (!ReadFile(h, buf, 4096, out r4k, IntPtr.Zero) || r4k == 0) break;
                if (Marshal.ReadInt64(buf, 0) == 0 && Marshal.ReadInt64(buf, 2048) == 0) empty4k++;
                rndOps++;
            }
            swRnd.Stop(); therm.Sample(h, isNvme);
            double rndSec = Math.Max(0.001, swRnd.Elapsed.TotalSeconds); double rndQ1 = (rndOps * 4096.0 / 1048576.0) / rndSec;
            string emptyTag = rndOps == 0 ? " [Non-4K Sector Geometry]" : ((rndOps > 100 && empty4k > rndOps * 0.9) ? (isSolid ? " [Unmapped/Empty FTL]" : " [Zero-Filled / Empty]") : "");
            row.ReadSpeedMBs = $"{peakSeq:F0} MB/s ({bestProf})";
            sb.AppendLine("--------------------------------------------------------------------------");
            sb.AppendLine($"MemoryST Multi-Profile Lab Benchmark (100% Read-Only | Clean LBA: {cleanPct}%):");
            if (isNvme) {
                sb.AppendLine($"  Profile 128K Q16T1:     {p128kQ16,7:F1} MB/s  (HMB / Narrow-MDTS Controller)");
                sb.AppendLine($"  Profile 512K Q8T1:      {p512kQ8,7:F1} MB/s  (Mid-Buffer ASIC Controller)");
                sb.AppendLine($"  Profile 1M   Q4T1:      {p1mQ4,7:F1} MB/s  (Heavy DRAM Sequential)");
            }
            sb.AppendLine($"  Profile 1M   Q1T1:      {seqQ1,7:F1} MB/s  (Data 15%/50%: {z15:F0}/{z50:F0} | Clean/95%: {zClean:F0}/{z95:F0})");
            if (isNvme) sb.AppendLine($"  RND4K Q32T1 (Queue 32): {rndQ32,7:F2} MB/s  ({(opsQ32 / secQ32):F0} IOPS)");
            sb.AppendLine($"  RND4K Q1T1  (Single):   {rndQ1,7:F2} MB/s  ({(rndOps / rndSec):F0} IOPS | Lat: {(rndSec * 1000.0 / Math.Max(1, rndOps)):F2} ms){emptyTag}"); if (isSolid && peakSeq > 100) { bool isQlc = row.IsQlcNand; bool hasDram = row.HasDramBuffer; double slcRatio = isQlc ? 0.22 : (hasDram ? 0.30 : 0.25); double estSlcGB = Math.Max(1.0, Math.Round(freeGB * slcRatio, 0)); double estPeakW = Math.Round(peakSeq * 0.85, 0); double directRatio = isQlc ? 0.05 : (hasDram ? 0.40 : 0.20); double estDirectW = Math.Max(40, Math.Round(peakSeq * directRatio, 0)); string nandTag = isQlc ? "Direct QLC" : "Direct TLC"; row.WriteEstDisplay = $"~{estPeakW}->{estDirectW} ({estSlcGB}G)"; sb.AppendLine($"  Write / SLC Forecast:   Est. SLC Cache ~{estSlcGB} GB | Peak Write ~{estPeakW} MB/s -> {nandTag} ~{estDirectW} MB/s (Read-Only Est.)"); }
        } finally { Marshal.FreeHGlobal(rawBuf); }
    }
    static void RunSurfaceLatencyProbe(SafeFileHandle h, bool isNvme, bool isSolid, long exactBytes, ThermalTracker therm, DriveSummaryRow_V76 row, StringBuilder sb) {
        const int blockSize = 524288; IntPtr rawBuf = Marshal.AllocHGlobal(blockSize + 4096);
        try {
            IntPtr buf = new IntPtr((rawBuf.ToInt64() + 4095L) & ~4095L);
            sb.AppendLine("--------------------------------------------------------------------------");
            sb.AppendLine("512-Zone Deep LBA Surface Matrix (64x8 Grid) ([.]<5ms  [:]5-20ms  [!]20-100ms  [#]>100ms):");
            double maxMs = 0, headSum = 0, tailSum = 0; bool headHasData = false; double slowThr = isSolid ? 15.0 : 45.0;
            int headCnt = 0, tailCnt = 0, tailSlowCnt = 0, bFast = 0, bNorm = 0, bSlow = 0, bCrit = 0, bErr = 0, consecErr = 0, dupFp = 0, zeroZ = 0;
            var seenHashes = new HashSet<long>(); var latList = new List<double>(512); StringBuilder grid = new StringBuilder("  "); Stopwatch swSurf = Stopwatch.StartNew();
            for (int z = 0; z < 512; z++) {
                double pct = z * (0.992 / 511.0); long offset = Math.Max(1048576L, ((long)(exactBytes * pct)) & ~4095L); long newPos;
                if (!SetFilePointerEx(h, offset, out newPos, 0)) { bErr++; consecErr++; grid.Append("[X]"); continue; }
                Stopwatch sw = Stopwatch.StartNew(); uint read; bool ok = ReadFile(h, buf, blockSize, out read, IntPtr.Zero); sw.Stop();
                if (isNvme && z % 16 == 0) therm.Sample(h, isNvme);
                double ms = sw.Elapsed.TotalMilliseconds;
                if (!ok || read == 0) { bErr++; consecErr++; grid.Append("[X]"); }
                else {
                    consecErr = 0; if (ms > maxMs) maxMs = ms; latList.Add(ms);
                    if (z < 128) { headSum += ms; headCnt++; } if (z >= 384) { tailSum += ms; tailCnt++; if (ms > slowThr) tailSlowCnt++; }
                    if (ms < 5.0) { bFast++; grid.Append("[.]"); } else if (ms < 20.0) { bNorm++; grid.Append("[:]"); } else if (ms < 100.0) { bSlow++; grid.Append("[!]"); } else { bCrit++; grid.Append("[#]"); }
                    long fp = 0; for (int pOff = 0; pOff < blockSize; pOff += 65536) { fp = ((fp << 7) | (fp >> 57)) ^ Marshal.ReadInt64(buf, pOff); }
                    if (fp == 0 || fp == -1L) zeroZ++; else { if (z <= 3) headHasData = true; if (!seenHashes.Add(fp)) dupFp++; }
                }
                if ((z + 1) % 64 == 0) { sb.AppendLine($"{grid} ({(int)(pct * 100):D2}%)"); grid.Clear(); grid.Append("  "); }
                if (consecErr >= 8 || swSurf.Elapsed.TotalSeconds > 25.0) { if (swSurf.Elapsed.TotalSeconds > 25.0) row.Warnings.Add("SURFACE TIMEOUT: Scan aborted at 25s (extremely slow/dying media)!"); sb.AppendLine("  [!] WATCHDOG ABORT: Read errors or 25s timeout exceeded (bad/dying media)."); break; }
            }
            row.MaxLatencyMs = $"{maxMs:F1} ms"; double headAvg = headCnt > 0 ? headSum / headCnt : 0; double tailAvg = tailCnt > 0 ? tailSum / tailCnt : 0;
             latList.Sort(); double p99Ms = latList.Count > 0 ? latList[(int)Math.Min(latList.Count - 1, latList.Count * 0.99)] : 0; double avgMs = 0; foreach (var l in latList) avgMs += l; if (latList.Count > 0) avgMs /= latList.Count; double avgSpanMBs = avgMs > 0.01 ? (0.5 / (avgMs / 1000.0)) : 0; double stabPct = latList.Count > 0 ? Math.Round(((bFast + (isSolid ? 0 : bNorm)) * 100.0) / latList.Count, 1) : 0;  double seekSum = 0; int seekCnt = 0; if (!isSolid && exactBytes > 2000000000L) { for (int s = 0; s < 16; s++) { long offA = Math.Max(1048576L, ((long)(exactBytes * (0.02 + s * 0.02))) & ~4095L); long offB = Math.Max(1048576L, ((long)(exactBytes * (0.98 - s * 0.02))) & ~4095L); long p1, p2; uint r1, r2; SetFilePointerEx(h, offA, out p1, 0); ReadFile(h, buf, 4096, out r1, IntPtr.Zero); Stopwatch swS = Stopwatch.StartNew(); if (SetFilePointerEx(h, offB, out p2, 0) && ReadFile(h, buf, 4096, out r2, IntPtr.Zero) && r2 > 0) { swS.Stop(); seekSum += swS.Elapsed.TotalMilliseconds; seekCnt++; } } } string seekInfo = seekCnt > 0 ? $" | Butterfly Seek: {(seekSum / seekCnt):F1} ms" : ""; sb.AppendLine($"  Latency Map (512 Zones): <5ms:{bFast} | 5-20ms:{bNorm} | 20-100ms:{bSlow} | >100ms:{bCrit} | ERR:{bErr} | P99:{p99Ms:F1}ms | Peak:{maxMs:F1}ms"); sb.AppendLine($"  Surface Stability:      {stabPct:F1}% Consistent (Full-Span Avg Read: {avgSpanMBs:F0} MB/s){seekInfo}");
            if (bErr > 0) { row.Warnings.Add($"SURFACE READ ERRORS: {bErr}/512 zones failed!"); row.BuyerGrade = "F"; }
            if (dupFp >= 70) { row.Warnings.Add($"FAKE LOOP DETECTED: {dupFp} zones returned identical data blocks!"); row.BuyerGrade = "F"; }
            if (headHasData && zeroZ >= 440 && maxMs < 0.45) row.Warnings.Add($"SUSPICIOUS ZERO-FILL: {zeroZ}/512 zones returned instant 0x00 after header (fake capacity risk).");
            if (bCrit > 0) row.Warnings.Add($"CRITICAL LATENCY: {bCrit} zones exceeded 100 ms (degraded NAND or weak HDD heads).");
            double tailMult = isSolid ? 5.0 : 8.0; double tailMinMs = isSolid ? 15.0 : 45.0; double minHead = isSolid ? 0.3 : 1.5;
            if (bCrit == 0 && tailSlowCnt >= 32 && headAvg > minHead && tailAvg > headAvg * tailMult && tailAvg > tailMinMs) row.Warnings.Add($"TAIL DEGRADATION: Tail ({tailAvg:F1} ms) is >{tailMult:F0}x slower than start ({headAvg:F1} ms).");
        } finally { Marshal.FreeHGlobal(rawBuf); }
    }
    static void ReportThermalStats(ThermalTracker therm, bool isSolidState, DriveSummaryRow_V76 row, StringBuilder sb) {
        if (therm.Count == 0) return; int delta = (therm.StartT > 0 && therm.MaxT >= therm.StartT) ? (therm.MaxT - therm.StartT) : 0; row.TempDisplay = $"{therm.StartT}/{therm.MaxT}/{therm.EndT}C";
        sb.AppendLine($"Thermal Telemetry:   Start: {therm.StartT} C | Peak: {therm.MaxT} C | End: {therm.EndT} C (Delta: +{delta} C)");
        if (delta >= 18 && therm.MaxT >= 70) row.Warnings.Add($"THERMAL SPIKE: Drive heated up by +{delta} C to {therm.MaxT} C (needs heatsink!)");
        if (therm.MaxT >= (isSolidState ? 75 : 55)) row.Warnings.Add($"CRITICAL OVERHEAT: Peak temperature reached {therm.MaxT} C!");
    }
    static void DeepAntiRefurbCheck(SafeFileHandle h, bool isNvme, long reportedHours, DriveSummaryRow_V76 row, StringBuilder sb) {
        if (isNvme) {
            IntPtr stLog = QueryNvme(h, 2, 0x06, 0, 564);
            if (stLog != IntPtr.Zero) {
                try {
                    ulong maxPoh = 0;
                    for (int slot = 0; slot < 20; slot++) {
                        int off = 4 + (slot * 28); byte stByte = Marshal.ReadByte(stLog, off); int resCode = stByte & 0x0F;
                        if (resCode != 0x0F) {
                            uint poh = (uint)Marshal.ReadInt32(stLog, off + 4);
                            if (resCode >= 2 && resCode <= 7) row.Warnings.Add($"PAST NVME SELF-TEST FAILURE: Code 0x{resCode:X} logged at {poh}h!");
                            if (poh > maxPoh && poh < 500000) maxPoh = poh; string stTxt = resCode == 0 ? "Passed" : (resCode == 1 ? "Aborted" : $"Err(0x{resCode:X})"); if (poh > 0 || resCode != 0) sb.AppendLine($"  Self-Test #{slot + 1}: {stTxt,-10} @ {poh} h");
                        }
                    }
                    if (reportedHours >= 0 && maxPoh > (ulong)reportedHours + 24) row.Warnings.Add($"TAMPERED HOURS (REFURB): SMART says {reportedHours}h, NVMe Self-Test Log says {maxPoh}h!");
                } finally { Marshal.FreeHGlobal(stLog); }
            }
        } else {
            IntPtr ataSt = QueryAtaCommand(h, 0xB0, 0xD5, 0x06, 0xC24F); if (ataSt == IntPtr.Zero) ataSt = QuerySatCommand(h, 0xB0, 0xD5, 0x06, 0xC24F); if (ataSt == IntPtr.Zero) ataSt = QuerySat12Command(h, 0xB0, 0xD5, 0x06, 0xC24F);
            if (ataSt != IntPtr.Zero) {
                try {
                    ushort maxLife = 0;
                    for (int i = 2; i <= 482; i += 24) { byte st = Marshal.ReadByte(ataSt, i + 1); ushort life = (ushort)Marshal.ReadInt16(ataSt, i + 2); if ((st & 0xF0) == 0x00 && st != 0 && life < 65000) { if (life > maxLife) maxLife = life; int sRes = st & 0x0F; string sTxt = sRes == 0 ? "Passed" : (sRes == 1 ? "Aborted" : $"Fail(0x{sRes:X})"); sb.AppendLine($"  Self-Test Log: {sTxt,-10} @ {life} h"); if (sRes >= 3) row.Warnings.Add($"PAST SELF-TEST FAILURE: Controller logged hardware test fail (0x{st:X2}) at {life}h!"); } }
                    if (reportedHours >= 0 && maxLife > reportedHours + 24) row.Warnings.Add($"TAMPERED HOURS (REFURB): SMART says {reportedHours}h, hidden ATA Self-Test Log says {maxLife}h!");
                } finally { Marshal.FreeHGlobal(ataSt); }
            }
        }
    }
    static void FinalizeBuyerGrade(DriveSummaryRow_V76 row) {
        if (row.BuyerGrade == "F" || row.BuyerGrade == "?") return;
        foreach (var w in row.Warnings) { if (w.Contains("FAKE") || w.Contains("TAMPERED") || w.Contains("CRITICAL") || w.Contains("ALERT")) { row.BuyerGrade = "F"; return; } }
        if (row.Warnings.Count >= 2 || (row.HealthPercent >= 0 && row.HealthPercent < 50)) row.BuyerGrade = "C";
        else if (row.Warnings.Count == 1 || (row.HealthPercent >= 0 && row.HealthPercent < 80)) row.BuyerGrade = "B";
        else if (row.MediaCategory == "NVMe SSD" && row.Warnings.Count == 0 && row.HealthPercent >= 90 && row.SiliconBadge.StartsWith("Tier1")) row.BuyerGrade = "EX"; else if (row.MediaCategory == "NVMe SSD" && row.Warnings.Count == 0 && row.HealthPercent >= 90 && row.SiliconBadge.StartsWith("Tier2")) row.BuyerGrade = "S";
        else row.BuyerGrade = "A";
    }
    static string BuildBar(int pct) { int filled = Math.Max(0, Math.Min(10, pct / 10)); return "[" + new string('#', filled) + new string('-', 10 - filled) + "]"; }
    static string GetAtaAttrName(byte id) {
        switch (id) {
            case 0x01: return "Raw Read Error Rate"; case 0x03: return "Spin-Up Time"; case 0x04: return "Start/Stop Count";
            case 0x05: return "Reallocated Sectors"; case 0x07: return "Seek Error Rate"; case 0x09: return "Power-On Hours";
            case 0x0A: return "Spin Retry Count"; case 0x0C: return "Power Cycle Count"; case 0xA8: return "SATA PHY Error Count";
            case 0xAA: return "Available Reserved Space"; case 0xAB: return "SSD Program Fail Count"; case 0xAC: return "SSD Erase Fail Count";
            case 0xAD: return "SSD Wear Leveling Count"; case 0xAE: return "Unexpected Power Loss"; case 0xB1: return "Wear Range Delta";
            case 0xB5: return "Program Fail Count Total"; case 0xB6: return "Erase Fail Count Total"; case 0xB7: return "Runtime Bad Block";
            case 0xB8: return "End-to-End Error"; case 0xBB: return "Reported Uncorrectable"; case 0xBC: return "Command Timeout";
            case 0xBD: return "High Fly Writes"; case 0xBE: return "Airflow Temperature"; case 0xBF: return "G-Sense Shock Rate";
            case 0xC0: return "Unsafe Shutdown Count"; case 0xC1: return "Load/Unload Cycle"; case 0xC2: return "Temperature Celsius";
            case 0xC3: return "Hardware ECC Recovered"; case 0xC4: return "Reallocation Event"; case 0xC5: return "Current Pending Sector";
            case 0xC6: return "Offline Uncorrectable"; case 0xC7: return "UDMA CRC Error Count"; case 0xC8: return "Multi-Zone Error Rate";
            case 0xCA: return "Percent Lifetime Used"; case 0xE7: return "SSD Life Left"; case 0xE8: return "Endurance Remaining";
            case 0xE9: return "Media Wearout Indicator"; case 0xF1: return "Total LBAs Written"; case 0xF2: return "Total LBAs Read";
            default: return "Vendor Specific Attr";
        }
    }
    static long ParseAtaSmart(IntPtr smartBuf, bool isSsd, DriveSummaryRow_V76 row, StringBuilder sb, out int outTemp) {
        outTemp = -1; long reallocated = -1, pending = -1, uncorrectable = -1, gSense = -1, highFly = -1, hours = -1, crcErr = -1, ssdLife = -1, loadCyc = -1;
        bool hasSpinAttr = false;
        if (!isSsd) { for (int k = 2; k <= 362; k += 12) { byte aid = Marshal.ReadByte(smartBuf, k); if (aid == 0x03 || aid == 0x0A) hasSpinAttr = true; } }
        sb.AppendLine("--------------------------------------------------------------------------");
        sb.AppendLine("Full S.M.A.R.T. Attribute Table (ID | Attribute | Cur | Wor | Raw):");
        for (int i = 2; i <= 362; i += 12) {
            byte id = Marshal.ReadByte(smartBuf, i); if (id == 0) continue;
            byte curVal = Marshal.ReadByte(smartBuf, i + 3); byte worVal = Marshal.ReadByte(smartBuf, i + 4);
            ulong raw48 = (ulong)Marshal.ReadByte(smartBuf, i + 5) | ((ulong)Marshal.ReadByte(smartBuf, i + 6) << 8) | ((ulong)Marshal.ReadByte(smartBuf, i + 7) << 16) |
                          ((ulong)Marshal.ReadByte(smartBuf, i + 8) << 24) | ((ulong)Marshal.ReadByte(smartBuf, i + 9) << 32) | ((ulong)Marshal.ReadByte(smartBuf, i + 10) << 40);
            ushort raw16 = (ushort)(raw48 & 0xFFFF);
            sb.AppendLine($"  [{id:X2}] {GetAtaAttrName(id),-25} | {curVal,3} | {worVal,3} | {raw48} (0x{raw48:X})");
            switch (id) {
                case 0x05: reallocated = raw16; break; case 0x09: hours = (long)(raw48 & 0xFFFFFFFF); break; case 0xBD: highFly = raw16; break; case 0xBF: gSense = raw16; break;
                case 0xC2: case 0xBE: byte tRaw = Marshal.ReadByte(smartBuf, i + 5); if (tRaw == 0) tRaw = Marshal.ReadByte(smartBuf, i + 6); if (tRaw > 75 && curVal >= 45 && curVal <= 85) tRaw = (byte)(100 - curVal); if (outTemp < 0 && tRaw > 0 && tRaw < 105) outTemp = tRaw; break;
                case 0xC5: pending = raw16; break; case 0xC6: uncorrectable = raw16; break; case 0xC1: loadCyc = (long)(raw48 & 0xFFFFFFFF); break; case 0xC7: crcErr = raw16; break;
                case 0xE7: case 0xCA: case 0xAD: if (!hasSpinAttr) { isSsd = true; if (!row.MediaCategory.Contains("SSD")) row.MediaCategory = row.MediaCategory == "USB" ? "USB-SSD" : "SSD (WMI)"; if (ssdLife < 0 && curVal <= 100) ssdLife = curVal; } break;
            }
        }
        if (!isSsd && (row.MediaCategory == "RAID" || row.MediaCategory == "Unknown")) row.MediaCategory = "HDD (WMI)";
        if (outTemp > 0) { row.TempDisplay = $"{outTemp} C"; if (outTemp >= 55 && !isSsd) row.Warnings.Add($"High HDD Temperature: {outTemp} C"); }
        if (hours >= 0) row.HoursDisplay = (isSsd && hours > 150000) ? $"{hours / 60} h*" : $"{hours} h";
        sb.AppendLine($"Critical Counters:   Realloc:{Math.Max(0,reallocated)} | Pending:{Math.Max(0,pending)} | Uncorr:{Math.Max(0,uncorrectable)} | CRC:{Math.Max(0,crcErr)} | G-Sense:{Math.Max(0,gSense)} | HighFly:{Math.Max(0,highFly)} | Park(C1):{Math.Max(0,loadCyc)}"); long badTotal = Math.Max(0, reallocated) + Math.Max(0, pending) + Math.Max(0, uncorrectable);
        if (reallocated > 0) row.Warnings.Add($"Reallocated Sectors (05): {reallocated}"); if (pending > 0) row.Warnings.Add($"Pending Sectors (C5): {pending}");
        if (uncorrectable > 0) row.Warnings.Add($"Uncorrectable Errors (C6): {uncorrectable}"); if (crcErr > 10) row.Warnings.Add($"SATA Cable CRC Errors (C7): {crcErr}");
        if (!isSsd && gSense > 50) row.Warnings.Add($"High G-Sense Shock (BF): {gSense}"); if (highFly > 100) row.Warnings.Add($"High Fly Writes (BD): {highFly}");
        if (badTotal > 0) { row.HealthStatus = "ALERT (Bad)"; row.BuyerGrade = "F"; } else if (isSsd && ssdLife >= 0) { row.HealthStatus = $"Good ({ssdLife}%)"; row.HealthPercent = (int)ssdLife; } else { row.HealthStatus = "Good (100%)"; row.HealthPercent = 100; }
        return hours;
    }
    static void RunAntiFakeChecks(DriveSummaryRow_V76 row, string model, string serial, double realGB, string pciVen, ushort nvmeVid, string ieeeOui) {
        bool isEnclosure = Regex.IsMatch(model, @"Enclosure|Bridge|Dock|Adapter|/", RegexOptions.IgnoreCase);
        var mTb = Regex.Match(model, @"\b(?<sz>1|1\.5|2|2\.5|3\.5|4|8|12|16|20|30|32)\s*TB\b", RegexOptions.IgnoreCase);
        if (!isEnclosure && mTb.Success) { double claimedGB = double.Parse(mTb.Groups["sz"].Value, CultureInfo.InvariantCulture) * 1000.0; if (realGB > 10 && realGB < claimedGB * 0.65) row.Warnings.Add($"FAKE CAPACITY: Model claims {claimedGB} GB, actual is {realGB:F1} GB!"); }
        var mGb = Regex.Match(model, @"\b(?<sz>500|512|1000|1024|2000|2048|4000|4096)\s*GB?\b", RegexOptions.IgnoreCase);
        if (!isEnclosure && mGb.Success) { double claimedGB = double.Parse(mGb.Groups["sz"].Value, CultureInfo.InvariantCulture); if (realGB > 10 && realGB < claimedGB * 0.65) row.Warnings.Add($"FAKE CAPACITY: Model claims {claimedGB} GB, actual is {realGB:F1} GB!"); }
        bool isVm = Regex.IsMatch(model, @"Virtual|VMware|QEMU|VBOX", RegexOptions.IgnoreCase);
        if (!isVm && (string.IsNullOrWhiteSpace(serial) || serial == "N/A" || Regex.IsMatch(serial, @"^[0_F\-\.\s]+$"))) row.Warnings.Add($"SUSPICIOUS SERIAL: '{serial}' (possible wipe/refurb).");
        if (model.IndexOf("Samsung", StringComparison.OrdinalIgnoreCase) >= 0 && pciVen != "????" && pciVen != "144D" && nvmeVid != 0x144D) row.Warnings.Add($"FAKE BRAND: Label claims Samsung, actual PCI is VEN_{pciVen}!");
        if (!string.IsNullOrEmpty(ieeeOui) && (ieeeOui == "00-00-00" || ieeeOui == "FF-FF-FF" || ieeeOui == "01-02-03" || ieeeOui == "12-34-56")) row.Warnings.Add($"INVALID IEEE OUI ({ieeeOui}): Unregistered controller ROM!");
    }
            static string VerifyRetailModelSpec(string model, string pciVen, ushort vid, string ctrl, string nand, uint hmbMB, DriveSummaryRow_V76 row) {
        string m = model.ToUpper(); bool isQlc = nand.Contains("QLC"); bool hasDram = ctrl.Contains("DRAM") && hmbMB == 0;
        if ((m.Contains("WD ") || m.Contains("WDC ") || m.Contains("SANDISK")) && pciVen != "????" && pciVen != "15B7" && pciVen != "1B4B" && pciVen != "1C5C" && pciVen != "1987" && vid != 0x15B7) { row.Warnings.Add($"FAKE BRAND: Claims WD/SanDisk, actual PCI is VEN_{pciVen}!"); return "COUNTERFEIT / WRONG SILICON [FAIL]"; }
        if ((m.Contains("CRUCIAL") || m.Contains("MICRON")) && pciVen != "????" && pciVen != "1344" && vid != 0x1344) { row.Warnings.Add($"FAKE BRAND: Claims Crucial/Micron, actual PCI is VEN_{pciVen}!"); return "COUNTERFEIT / WRONG SILICON [FAIL]"; }
        if (m.Contains("HYNIX") && pciVen != "????" && pciVen != "1C5C" && vid != 0x1C5C) { row.Warnings.Add($"FAKE BRAND: Claims SK Hynix, actual PCI is VEN_{pciVen}!"); return "COUNTERFEIT / WRONG SILICON [FAIL]"; }
        bool isFlagship = m.Contains("980 PRO") || m.Contains("990 PRO") || m.Contains("970 EVO") || m.Contains("SN850") || m.Contains("KC3000") || m.Contains("FURY RENEGADE") || m.Contains("LEGEND 960") || m.Contains("S70 BLADE") || m.Contains("P41") || m.Contains("P44 PRO") || m.Contains("T700") || m.Contains("T705") || m.Contains("MP700");
        if (isFlagship) {
            if (isQlc || !hasDram) { row.Warnings.Add("SPEC MISMATCH: Flagship model missing expected DRAM+TLC hardware!"); return "Flagship Spec Mismatch [SUSPICIOUS]"; }
            return "Verified Flagship Retail Spec (Original DRAM + 3D TLC) [OK]";
        }
        bool isMidTlc = m.Contains("SN540") || m.Contains("SN550") || m.Contains("SN570") || m.Contains("SN580") || m.Contains("SN770") || m.Contains("990 EVO") || m.Contains("NM790") || Regex.IsMatch(m, @"\bGM7\b") || m.Contains("VP4300");
        if (isMidTlc) return isQlc ? "Downgraded QLC Revision [WARN]" : "Verified Original Retail Spec (3D TLC) [OK]";
        bool isLottery = m.Contains("NV2") || m.Contains("NV3") || m.Contains("LEGEND 710") || m.Contains("LEGEND 800") || Regex.IsMatch(m, @"\bP3(\s+PLUS)?\b") || m.Contains("AS2280") || m.Contains("NV3000") || m.Contains("NV7000");
        if (isLottery) return isQlc ? "Retail Lottery Model: QLC Batch Detected [WARN: QLC]" : "Retail Lottery Model: Lucky 3D TLC Batch [GOOD: TLC]";
        return isQlc ? "Standard Retail Drive (3D QLC) [OK]" : "Standard Retail Drive (3D TLC) [OK]";
    }
    static string DecodeFwArchitecture(string fw) { if (string.IsNullOrWhiteSpace(fw) || fw == "N/A") return ""; string u = fw.ToUpper(); if (u.StartsWith("SBFM") || u.StartsWith("SBFA")) return "Phison S11/E8 Reference FW"; if (u.StartsWith("ECFM") || u.StartsWith("EDFM") || u.StartsWith("EGFM")) return "Phison E12/E16/E18 8-Ch DRAM"; if (u.StartsWith("ELFM") || u.StartsWith("ERFM") || u.StartsWith("EPFM")) return "Phison E19T/E21T/E27T 4-Ch HMB"; if (u.StartsWith("VC2S") || u.StartsWith("VC1S")) return "Realtek RTS5766DL/5772DL 4-Ch HMB"; if (u.StartsWith("H22") || u.StartsWith("H23") || u.StartsWith("H24")) return "Maxio MAP1202/1602 Agile-ECC4"; if (Regex.IsMatch(u, @"^[UVW][0-9]{4}")) return "Silicon Motion SM226x/2508 LDPC"; if (u.StartsWith("3300") || u.StartsWith("2300") || u.StartsWith("7311")) return "WD/SanDisk In-House BiCS"; return ""; }
    static string EvaluateSiliconTier(string ctrl, string nand, uint hmbMB, double mdtsKB, List<string> sigs, ushort vid, ushort ssvid, DriveSummaryRow_V76 row) { string joined = string.Join(" ", sigs); bool isQlc = nand.Contains("QLC"); bool hasDram = ctrl.Contains("DRAM") && hmbMB == 0; bool is8Ch = ctrl.Contains("8-ch"); var flags = new List<string>(); if (joined.IndexOf("com.example", StringComparison.OrdinalIgnoreCase) >= 0) flags.Add("Reference FW NQN"); if (vid != 0 && ssvid != 0 && vid != ssvid && ssvid != 0xFFFF) flags.Add($"Subsys:0x{ssvid:X4}"); if (isQlc) { row.Warnings.Add("ENTRY-LEVEL SILICON: QLC NAND architecture."); flags.Add("Low-Endurance QLC"); } string tierName = isQlc ? "Tier 4 (Entry QLC)" : ((hasDram && is8Ch) ? "Tier 1 (Flagship DRAM + TLC)" : ((hasDram || hmbMB >= 128 || (hmbMB >= 64 && mdtsKB >= 512)) ? "Tier 2 (Balanced HMB + TLC)" : "Tier 3 (Budget 4-Ch HMB + TLC)")); return flags.Count > 0 ? $"{tierName} [{string.Join(" | ", flags)}]" : $"{tierName} [Verified OEM]"; }
    static string DeduceController(string ven, string dev, List<string> sigs) {
        string joined = string.Join(" ", sigs);
        if (joined.Contains("RL6577") || dev == "5766") return "Realtek RTS5766DL (PCIe 3.0 x4, 4-ch, HMB)";
        if (joined.Contains("RL6447") || dev == "5762") return "Realtek RTS5762 (PCIe 3.0 x4, 8-ch, DRAM)";
        if (joined.Contains("RL6643") || dev == "5772") return "Realtek RTS5772DL (PCIe 4.0 x4, 4-ch, HMB)";
        if (dev == "5777") return "Realtek RTS5777DL (PCIe 5.0 x4, 8-ch, DRAM)";
        if (ven == "15B7") { if (dev == "5014") return "WD/SanDisk SN540/SN570 (4-ch, HMB)"; if (dev == "5017" || dev == "5019") return "WD/SanDisk SN770/SN580 (4-ch, HMB)"; if (dev == "5030" || dev == "5011") return "WD Black SN850/SN850X (8-ch, DRAM)"; return $"SanDisk / WD ASIC (DEV_{dev})"; } if (ven == "144D") { if (dev == "A80A") return "Samsung Elpis (8-ch, DRAM)"; if (dev == "A80C") return "Samsung Pascal (8-ch, DRAM)"; if (dev == "A80D") return "Samsung Piccolo (4-ch, HMB)"; if (dev == "A808" || dev == "A809") return "Samsung Phoenix/Pablo (DRAM)"; return $"Samsung ASIC (DEV_{dev})"; } if (ven == "1C5C") { if (dev == "174A") return "SK Hynix Aries (8-ch, DRAM)"; if (dev == "1958") return "SK Hynix Alistar (8-ch, DRAM)"; return $"SK Hynix ASIC (DEV_{dev})"; }
        if (ven == "126F" || (ven != "????" && (dev.StartsWith("226") || dev == "2508"))) { if (dev == "2262") return "Silicon Motion SM2262EN (8-ch, DRAM)"; if (dev == "2263") return "Silicon Motion SM2263XT (4-ch, HMB)"; if (dev == "2264") return "Silicon Motion SM2264 (8-ch, DRAM)"; if (dev == "2267") return "Silicon Motion SM2267G (4-ch, DRAM)"; if (dev == "2268") return "Silicon Motion SM2268XT (4-ch, HMB)"; if (dev == "2269") return "Silicon Motion SM2269XT (4-ch, HMB)"; if (dev == "2508") return "Silicon Motion SM2508 (8-ch, DRAM)"; return $"Silicon Motion SM{dev}"; }
        if (ven == "1987" || (ven != "????" && (dev.StartsWith("501") || dev.StartsWith("502") || dev.StartsWith("503")))) { if (dev == "5012") return "Phison PS5012-E12 (8-ch, DRAM)"; if (dev == "5013" || dev == "5015") return $"Phison PS{dev}-E13T/E15T (4-ch, HMB)"; if (dev == "5016" || dev == "5018") return $"Phison PS{dev}-E16/E18 (8-ch, DRAM)"; if (dev == "5019" || dev == "5021" || dev == "5027") return $"Phison PS{dev}-E19T/E21T/E27T (4-ch, HMB)"; if (dev == "5026") return "Phison PS5026-E26 (8-ch, DRAM)"; if (dev == "5031") return "Phison PS5031-E31T (4-ch, HMB)"; return $"Phison PS{dev}"; }
        if (ven == "1E4B" || (ven != "????" && (dev.StartsWith("120") || dev.StartsWith("160")))) { if (dev == "1202") return "Maxio MAP1202 (4-ch, HMB)"; if (dev == "1602") return "Maxio MAP1602 (4-ch, HMB)"; return $"Maxio MAP{dev}"; }
        if (ven == "1E49" || (ven != "????" && (dev.StartsWith("522") || dev.StartsWith("523") || dev == "5666"))) { if (dev == "5220" || dev == "5221") return $"InnoGrit IG{dev} (4-ch, HMB)"; if (dev == "5236" || dev == "5666") return $"InnoGrit IG{dev} (8-ch, DRAM)"; return $"InnoGrit IG{dev}"; }
        return $"Vendor PCI VEN_{ven} (Chip ID: DEV_{dev})";
    }
    static string DeduceNand(string pciVen, List<string> sigs, IntPtr smart, double capGB, DriveSummaryRow_V76 row) {
        string joined = string.Join(" ", sigs); string rawTag = sigs.Count > 0 ? $" [Raw FW Tags: {string.Join(", ", sigs)}]" : "";
                if (joined.Contains("2CC30832") || joined.Contains("2CD30C32") || joined.Contains("B68S") || joined.Contains("B58R") || joined.Contains("B47R") || joined.Contains("B37R") || joined.Contains("B27B") || joined.Contains("B17A")) return "Micron 3D TLC (B17-B68S / FlashID) [GOOD: TLC]" + rawTag;
        if (Regex.IsMatch(joined, @"\b(BiCS[4568]|BICS[4568]|TH58[A-Z0-9]+|TC58[A-Z0-9]+)\b") || joined.Contains("983E98B3")) return "Kioxia/WD BiCS 3D TLC (96L-218L) [GOOD: TLC]" + rawTag;
        if (joined.Contains("X3-9070") || joined.Contains("X2-9060") || joined.Contains("X1-9050") || joined.Contains("YMN09") || joined.Contains("YMN10")) return "YMTC Xtacking 3D TLC (128L/232L) [GOOD: TLC]" + rawTag;
        if (joined.Contains("_tH3V8") || joined.Contains("_tH3V9") || joined.Contains("AD5E2833")) return "SK Hynix 238L+ 3D TLC V8/V9 [GOOD: TLC]" + rawTag;
        if (joined.Contains("X3-6070") || joined.Contains("X2-6070") || joined.Contains("N58R") || joined.Contains("N28A") || joined.Contains("N18A") || joined.Contains("2CD31C32")) { row.Warnings.Add("QLC NAND detected (Micron/YMTC QLC)"); return "3D QLC NAND (N18-N58 / YMTC-6070) [WARN: QLC]" + rawTag; }
        if (joined.Contains("_tH3V7")) return "SK Hynix 176L 3D TLC V7 (_tH3V7) [GOOD: TLC]" + rawTag; if (joined.Contains("_tH3V6")) return "SK Hynix 128L 3D TLC V6 (_tH3V6) [GOOD: TLC]" + rawTag;
        
        if (joined.Contains("N38A") || joined.Contains("N48R")) { row.Warnings.Add("QLC NAND detected (Micron/Intel QLC)"); return "Micron/Intel 3D QLC (N38A/N48R) [WARN: QLC]" + rawTag; }
        if (Regex.IsMatch(joined, @"_t[A-Z0-9]+")) return "3D TLC (prefix '_t') [GOOD: TLC]" + rawTag; if (Regex.IsMatch(joined, @"_q[A-Z0-9]+")) { row.Warnings.Add("QLC NAND detected (prefix '_q')"); return "3D QLC (prefix '_q') [WARN: QLC]" + rawTag; }
        string fab = pciVen == "15B7" ? "SanDisk/Kioxia BiCS NAND" : (pciVen == "144D" ? "Samsung V-NAND" : (pciVen == "1C5C" ? "SK Hynix 3D NAND" : ((pciVen == "1344" || pciVen == "8086") ? "Micron/Intel 3D NAND" : "")));
        string cellType = "NAND Die ID hidden by firmware";
        if (smart != IntPtr.Zero && capGB > 10) {
            byte used = Marshal.ReadByte(smart, 5); decimal writeGB = ReadUInt128AsDecimal(smart, 48) * 0.000512m;
            if (used >= 10 && used < 250 && writeGB > 0) { double estTbw = ((double)writeGB * 100.0) / used / 1000.0; double peCycles = (estTbw * 1000.0) / capGB; cellType = peCycles >= 350 ? $"3D TLC (~{estTbw:F0} TBW / ~{peCycles:F0} P/E) [GOOD]" : $"Likely 3D QLC (~{estTbw:F0} TBW / ~{peCycles:F0} P/E) [QLC]"; }
        }
        return (string.IsNullOrEmpty(fab) ? cellType : $"{fab} | {cellType}") + rawTag;
    }
    static decimal ReadUInt128AsDecimal(IntPtr ptr, int offset) { ulong low = (ulong)Marshal.ReadInt64(ptr, offset); ulong high = (ulong)Marshal.ReadInt64(ptr, offset + 8); if (high > 0xFFFFFFFFUL) return (decimal)low; return (decimal)high * 18446744073709551616m + (decimal)low; }
    static List<string> FindAllSignatures(IntPtr ptr, int start, int end) { var list = new List<string>(); StringBuilder cur = new StringBuilder(); for (int i = start; i < end; i++) { byte b = Marshal.ReadByte(ptr, i); if (b >= 33 && b <= 126) cur.Append((char)b); else { if (cur.Length >= 3) list.Add(cur.ToString()); cur.Clear(); } } if (cur.Length >= 3) list.Add(cur.ToString()); return list; }
    static bool IsZero(IntPtr ptr, int offset, int len) { for (int i = 0; i < len; i++) if (Marshal.ReadByte(ptr, offset + i) != 0) return false; return true; }
    static IntPtr QueryNvme(SafeFileHandle h, uint dataType, uint reqVal, uint subVal, int dataLen) {
        int totalSize = 48 + dataLen; IntPtr buf = Marshal.AllocHGlobal(totalSize); ZeroMem(buf, totalSize);
        Marshal.WriteInt32(buf, 0, 50); Marshal.WriteInt32(buf, 8, 3); Marshal.WriteInt32(buf, 12, (int)dataType); Marshal.WriteInt32(buf, 16, (int)reqVal); Marshal.WriteInt32(buf, 20, (int)subVal); Marshal.WriteInt32(buf, 24, 40); Marshal.WriteInt32(buf, 28, dataLen);
        uint ret; if (!DeviceIoControl(h, IOCTL_STORAGE_QUERY_PROPERTY, buf, totalSize, buf, totalSize, out ret, IntPtr.Zero) || ret < 64) { ZeroMem(buf, totalSize); Marshal.WriteInt32(buf, 0, 49); Marshal.WriteInt32(buf, 8, 3); Marshal.WriteInt32(buf, 12, (int)dataType); Marshal.WriteInt32(buf, 16, (int)reqVal); Marshal.WriteInt32(buf, 20, (int)subVal); Marshal.WriteInt32(buf, 24, 40); Marshal.WriteInt32(buf, 28, dataLen); if (!DeviceIoControl(h, IOCTL_STORAGE_QUERY_PROPERTY, buf, totalSize, buf, totalSize, out ret, IntPtr.Zero) || ret < 64) { Marshal.FreeHGlobal(buf); return IntPtr.Zero; } }
        IntPtr res = Marshal.AllocHGlobal(dataLen); for (int i = 0; i < dataLen; i++) Marshal.WriteByte(res, i, Marshal.ReadByte(buf, 48 + i)); Marshal.FreeHGlobal(buf); return res;
    }
    static IntPtr QueryAtaCommand(SafeFileHandle h, byte ataCmd, byte feature, byte lbaLow, ushort lbaMidHigh) {
        bool is64 = Marshal.SizeOf(typeof(IntPtr)) == 8; int hdrSize = is64 ? 48 : 32; int totalSize = hdrSize + 512; IntPtr buf = Marshal.AllocHGlobal(totalSize); ZeroMem(buf, totalSize);
        Marshal.WriteInt16(buf, 0, (short)hdrSize); Marshal.WriteInt16(buf, 2, 0x02); Marshal.WriteInt32(buf, 8, 512); Marshal.WriteInt32(buf, 12, 5); Marshal.WriteInt32(buf, is64 ? 24 : 20, hdrSize); int tfOffset = is64 ? 40 : 20;
        Marshal.WriteByte(buf, tfOffset + 0, feature); Marshal.WriteByte(buf, tfOffset + 1, 1); Marshal.WriteByte(buf, tfOffset + 2, lbaLow); Marshal.WriteByte(buf, tfOffset + 3, (byte)(lbaMidHigh & 0xFF)); Marshal.WriteByte(buf, tfOffset + 4, (byte)((lbaMidHigh >> 8) & 0xFF)); Marshal.WriteByte(buf, tfOffset + 6, ataCmd);
        uint ret; if (!DeviceIoControl(h, IOCTL_ATA_PASS_THROUGH, buf, totalSize, buf, totalSize, out ret, IntPtr.Zero) || IsZero(buf, hdrSize, 512)) { Marshal.FreeHGlobal(buf); return IntPtr.Zero; }
        IntPtr res = Marshal.AllocHGlobal(512); for (int i = 0; i < 512; i++) Marshal.WriteByte(res, i, Marshal.ReadByte(buf, hdrSize + i)); Marshal.FreeHGlobal(buf); return res;
    }
    static IntPtr QuerySatCommand(SafeFileHandle h, byte ataCmd, byte feature, byte lbaLow, ushort lbaMidHigh) { IntPtr r = SendScsiAta(h, 0x85, 16, 0x0E, ataCmd, feature, lbaLow, lbaMidHigh, true); if (r == IntPtr.Zero) r = SendScsiAta(h, 0x85, 16, 0x00, ataCmd, feature, lbaLow, lbaMidHigh, true); return r; }
    static IntPtr QuerySat12Command(SafeFileHandle h, byte ataCmd, byte feature, byte lbaLow, ushort lbaMidHigh) {
        IntPtr r = SendScsiAta(h, 0xA1, 12, 0x0E, ataCmd, feature, lbaLow, lbaMidHigh, true);
        if (r == IntPtr.Zero) r = SendScsiAta(h, 0xA1, 12, 0x00, ataCmd, feature, lbaLow, lbaMidHigh, true);
        if (r == IntPtr.Zero) r = SendScsiAta(h, 0x85, 16, 0x0E, ataCmd, feature, lbaLow, lbaMidHigh, false);
        if (r == IntPtr.Zero) r = SendScsiAta(h, 0xA1, 12, 0x0E, ataCmd, feature, lbaLow, lbaMidHigh, false);
        
        return r;
    }
    static IntPtr SendScsiAta(SafeFileHandle h, byte op, byte cdbLen, byte flg, byte ataCmd, byte feature, byte lbaLow, ushort lbaMidHigh, bool direct) {
        bool is64 = Marshal.SizeOf(typeof(IntPtr)) == 8; int sptSize = is64 ? 56 : 44; int totalSpt = direct ? (sptSize + 32) : (sptSize + 32 + 512);
        IntPtr dataBuf = direct ? Marshal.AllocHGlobal(512) : IntPtr.Zero; if (direct) ZeroMem(dataBuf, 512);
        IntPtr spt = Marshal.AllocHGlobal(totalSpt); ZeroMem(spt, totalSpt);
        try {
            Marshal.WriteInt16(spt, 0, (short)sptSize); Marshal.WriteByte(spt, 6, cdbLen); Marshal.WriteByte(spt, 7, 32); Marshal.WriteByte(spt, 8, 1); Marshal.WriteInt32(spt, 12, 512); Marshal.WriteInt32(spt, 16, 1);
            if (direct) Marshal.WriteIntPtr(spt, is64 ? 24 : 20, dataBuf); else Marshal.WriteIntPtr(spt, is64 ? 24 : 20, new IntPtr(sptSize + 32));
            Marshal.WriteInt32(spt, is64 ? 32 : 24, sptSize); int cdbOff = is64 ? 36 : 28;
            Marshal.WriteByte(spt, cdbOff + 0, op); Marshal.WriteByte(spt, cdbOff + 1, 4 << 1); Marshal.WriteByte(spt, cdbOff + 2, flg);
            if (cdbLen == 16) { Marshal.WriteByte(spt, cdbOff + 4, feature); Marshal.WriteByte(spt, cdbOff + 6, 1); Marshal.WriteByte(spt, cdbOff + 8, lbaLow); Marshal.WriteByte(spt, cdbOff + 10, (byte)(lbaMidHigh & 0xFF)); Marshal.WriteByte(spt, cdbOff + 12, (byte)((lbaMidHigh >> 8) & 0xFF)); Marshal.WriteByte(spt, cdbOff + 14, ataCmd); }
            else { Marshal.WriteByte(spt, cdbOff + 3, feature); Marshal.WriteByte(spt, cdbOff + 4, 1); Marshal.WriteByte(spt, cdbOff + 5, lbaLow); Marshal.WriteByte(spt, cdbOff + 6, (byte)(lbaMidHigh & 0xFF)); Marshal.WriteByte(spt, cdbOff + 7, (byte)((lbaMidHigh >> 8) & 0xFF)); Marshal.WriteByte(spt, cdbOff + 9, ataCmd); }
            uint ret; uint ioctl = direct ? IOCTL_SCSI_PASS_THROUGH_DIRECT : IOCTL_SCSI_PASS_THROUGH;
            if (!DeviceIoControl(h, ioctl, spt, totalSpt, spt, totalSpt, out ret, IntPtr.Zero)) { if (direct) Marshal.FreeHGlobal(dataBuf); return IntPtr.Zero; }
            if (direct) { if (IsZero(dataBuf, 0, 512)) { Marshal.FreeHGlobal(dataBuf); return IntPtr.Zero; } return dataBuf; }
            if ((Marshal.ReadByte(spt, sptSize + 2) & 0x0F) >= 2 || IsZero(spt, sptSize + 32, 512)) return IntPtr.Zero;
            IntPtr res = Marshal.AllocHGlobal(512); for (int i = 0; i < 512; i++) Marshal.WriteByte(res, i, Marshal.ReadByte(spt, sptSize + 32 + i)); return res;
        } finally { Marshal.FreeHGlobal(spt); }
    }
    static IntPtr QueryPredictFailure(SafeFileHandle h) {
        IntPtr outBuf = Marshal.AllocHGlobal(516); ZeroMem(outBuf, 516); uint ret;
        if (!DeviceIoControl(h, IOCTL_STORAGE_PREDICT_FAILURE, IntPtr.Zero, 0, outBuf, 516, out ret, IntPtr.Zero) || IsZero(outBuf, 6, 360)) { Marshal.FreeHGlobal(outBuf); return IntPtr.Zero; }
        IntPtr res = Marshal.AllocHGlobal(512); for (int i = 0; i < 512; i++) Marshal.WriteByte(res, i, Marshal.ReadByte(outBuf, 4 + i));
        Marshal.FreeHGlobal(outBuf); return res;
    }
    static string ReadAtaString(IntPtr id, int offset, int len) { StringBuilder sb = new StringBuilder(); for (int i = 0; i < len; i += 2) { byte b1 = Marshal.ReadByte(id, offset + i + 1); byte b2 = Marshal.ReadByte(id, offset + i); if (b1 == 0) break; if (b1 >= 32 && b1 <= 126) sb.Append((char)b1); if (b2 == 0) break; if (b2 >= 32 && b2 <= 126) sb.Append((char)b2); } string res = sb.ToString().Trim(); return string.IsNullOrEmpty(res) ? "N/A" : res; }
}
'@
if ($env:TEMP -and -not (Test-Path $env:TEMP)) { New-Item -ItemType Directory -Path $env:TEMP -Force | Out-Null }
if (-not ("MemoryST_V76" -as [type])) { Add-Type -TypeDefinition $csharpCode }
Write-Host "`n  ==========================================================================" -ForegroundColor Cyan
Write-Host "   M E M O R Y S T   v76.0  |  Copy-Paste Storage Forensics & Lab Benchmark" -ForegroundColor Cyan
Write-Host "   100% Open-Source | Read-Only | NVMe / SATA / HDD / USB-SAT / WMI" -ForegroundColor DarkCyan
Write-Host "  ==========================================================================`n" -ForegroundColor Cyan
$trimDisabled = (Get-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem" -Name "DisableDeleteNotify" -ErrorAction SilentlyContinue).DisableDeleteNotify
$globalTrim = ($null -eq $trimDisabled) -or ($trimDisabled -eq 0)
$virtualBuses = @('File Backed Virtual', 'Spaces', 'iSCSI')
$allWmiDisks = Get-CimInstance Win32_DiskDrive -OperationTimeoutSec 3 -ErrorAction SilentlyContinue
$wmiSmartList = Get-CimInstance -Namespace root\wmi -ClassName MSStorageDriver_ATAPISmartData -OperationTimeoutSec 3 -ErrorAction SilentlyContinue
$filteredDisks = @()
$physDisks = Get-PhysicalDisk -ErrorAction SilentlyContinue
if ($physDisks) { foreach ($diskObj in $physDisks) { if (($diskObj.BusType -notin $virtualBuses) -and ($diskObj.DeviceId -match '^\d+$') -and ($diskObj.MediaType -ne 'Unspecified' -or $diskObj.Size -gt 0)) { $filteredDisks += $diskObj } } }
elseif ($allWmiDisks) { foreach ($wObj in $allWmiDisks) { if ($wObj.DeviceID -match 'PHYSICALDRIVE(\d+)$' -and $wObj.Size -gt 0) { $filteredDisks += [PSCustomObject]@{ DeviceId = $Matches[1]; BusType = $wObj.InterfaceType; FriendlyName = $wObj.Model; Size = $wObj.Size } } } }
for ($i = 0; $i -lt $filteredDisks.Count; $i++) { for ($j = $i + 1; $j -lt $filteredDisks.Count; $j++) { if ([int]$filteredDisks[$j].DeviceId -lt [int]$filteredDisks[$i].DeviceId) { $tmp = $filteredDisks[$i]; $filteredDisks[$i] = $filteredDisks[$j]; $filteredDisks[$j] = $tmp } } }
$summaryList = @()
foreach ($d in $filteredDisks) {
    $num = [int]$d.DeviceId; $letterArr = @()
    $volParts = @(); $lowSpc = $false; $sumFreeGB = 0.0; foreach ($p in (Get-Partition -DiskNumber $num -ErrorAction SilentlyContinue)) { if ($p.DriveLetter -match '^[A-Z]$') { $dl = $p.DriveLetter + ":"; $vObj = Get-CimInstance Win32_Volume -Filter "DriveLetter='$dl'" -OperationTimeoutSec 2 -ErrorAction SilentlyContinue; $dirty = ($vObj -and $vObj.DirtyBitSet -eq $true); $letterArr += $(if ($dirty) { "$dl[DIRTY]" } else { $dl }); if ($vObj -and $vObj.Capacity -gt 0) { $usedPct = [math]::Round((($vObj.Capacity - $vObj.FreeSpace) * 100.0) / $vObj.Capacity, 0); $freeGB = [math]::Round($vObj.FreeSpace / 1GB, 1); $sumFreeGB += $freeGB; if ($usedPct -ge 85) { $lowSpc = $true }; $volParts += "$dl (${usedPct}% used, ${freeGB} GB free)" } } }; $volInfoStr = $volParts -join " | "
    $letters = if ($letterArr.Count -gt 0) { $letterArr -join "," } else { "No Letter" }
    $exactBytes = if ($d.Size) { [long]$d.Size } else { 0L }
    $pciHwId = ""; $curSpd = 0; $maxSpd = 0; $curWid = 0; $maxWid = 0; $pnpId = ""
    try { $s = [IO.File]::Open("\\.\PhysicalDrive$num", 'Open', 'Read', 'ReadWrite'); $b = New-Object byte[] 4096; $s.Read($b, 0, 4096) | Out-Null; $s.Dispose() } catch { }
    try {
        $wmi = $null; foreach ($wItem in $allWmiDisks) { if ($wItem.Index -eq $num) { $wmi = $wItem; break } }
        if ($exactBytes -eq 0L -and $wmi -and $wmi.Size) { $exactBytes = [long]$wmi.Size }
        if ($wmi -and $wmi.PNPDeviceID) {
            $pnpId = $wmi.PNPDeviceID; $pnp = Get-PnpDevice -InstanceId $pnpId -ErrorAction Stop
            $parent = Get-PnpDeviceProperty -InstanceId (@($pnp)[0].InstanceId) -KeyName "DEVPKEY_Device_Parent" -ErrorAction Stop
            $pciHwId = (Get-PnpDeviceProperty -InstanceId $parent.Data -KeyName "DEVPKEY_Device_HardwareIds" -ErrorAction Stop).Data -join ";"
            $curSpd = ((Get-PnpDeviceProperty -InstanceId $parent.Data -KeyName "DEVPKEY_PciDevice_CurrentLinkSpeed" -ErrorAction SilentlyContinue).Data -as [int]) -bor 0
            $maxSpd = ((Get-PnpDeviceProperty -InstanceId $parent.Data -KeyName "DEVPKEY_PciDevice_MaxLinkSpeed" -ErrorAction SilentlyContinue).Data -as [int]) -bor 0
            $curWid = ((Get-PnpDeviceProperty -InstanceId $parent.Data -KeyName "DEVPKEY_PciDevice_CurrentLinkWidth" -ErrorAction SilentlyContinue).Data -as [int]) -bor 0
            $maxWid = ((Get-PnpDeviceProperty -InstanceId $parent.Data -KeyName "DEVPKEY_PciDevice_MaxLinkWidth" -ErrorAction SilentlyContinue).Data -as [int]) -bor 0
        }
    } catch { }
    $wmiPtr = [IntPtr]::Zero
    try {
        if ($wmiSmartList -and $pnpId) {
            foreach ($ws in $wmiSmartList) {
                if ($ws.InstanceName -and (($ws.InstanceName -replace '_0$','') -ieq $pnpId) -and $ws.VendorSpecific) {
                    $wmiPtr = [System.Runtime.InteropServices.Marshal]::AllocHGlobal(512)
                    for ($b = 0; $b -lt [Math]::Min(512, $ws.VendorSpecific.Length); $b++) { [System.Runtime.InteropServices.Marshal]::WriteByte($wmiPtr, $b, $ws.VendorSpecific[$b]) }
                    break
                }
            }
        }
        $row = [MemoryST_V76]::Inspect($num, $letters, $volInfoStr, $sumFreeGB, $lowSpc, $d.BusType, $d.FriendlyName, $exactBytes, $pciHwId, $curSpd, $maxSpd, $curWid, $maxWid, $globalTrim, $SpeedTest, $SurfaceScan, $wmiPtr)
        Write-Host $row.FullReport -NoNewline; $summaryList += $row
    } finally { if ($wmiPtr -ne [IntPtr]::Zero) { [System.Runtime.InteropServices.Marshal]::FreeHGlobal($wmiPtr) } }
}
Write-Host "================ MEMORYST SYSTEM STORAGE SUMMARY ================" -ForegroundColor Cyan
$tableRows = @()
foreach ($item in $summaryList) { $tableRows += [PSCustomObject]@{ 'Vol' = $item.Letters; 'Type' = $item.MediaCategory; 'Silicon' = $item.SiliconBadge; 'Model' = (($item.Model -replace '\s+', ' ').Trim()); 'GB' = $item.CapacityGB; 'Health' = $item.HealthStatus; 'Temp' = $item.TempDisplay; 'Hours' = $item.HoursDisplay; 'ReadPeak' = $item.ReadSpeedMBs; 'WriteEst' = $item.WriteEstDisplay; 'MaxLat' = $item.MaxLatencyMs; 'Grade' = $item.BuyerGrade; 'Status' = $item.AlertBadge } }
if ($summaryList.Count -eq 0) { Write-Host "  [!] No physical storage devices detected." -ForegroundColor Yellow } else { $tableRows | Format-Table -AutoSize | Out-String -Width 240 | Write-Host }
[Console]::Out.Flush()
}
