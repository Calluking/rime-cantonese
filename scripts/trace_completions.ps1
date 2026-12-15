# Run in a fresh 64-bit PowerShell 7 process. Use a new, disposable profile.
param(
    [Parameter(Mandatory)][string]$ProfilePath,
    [string]$Weasel = 'C:\Program Files\Rime\weasel-0.17.4',
    [string]$Cases = "$PSScriptRoot/../extras/context/completion-cases.txt",
    [switch]$DisableCompletion
)
$ErrorActionPreference = 'Stop'
$repo = Split-Path $PSScriptRoot
$shared = (Resolve-Path "$Weasel/data").Path
$null = Resolve-Path "$Weasel/rime.dll"
$env:PATH = "$Weasel;$env:PATH"
$root = (New-Item -ItemType Directory -Path $ProfilePath).FullName
Copy-Item "$repo/*.yaml","$repo/essay-cantonese.txt","$repo/opencc","$repo/extras/context/lua","$repo/extras/context/jyut6ping3.custom.yaml" $root -Recurse
"patch:`n  schema_list:`n    - schema: jyut6ping3" | Set-Content "$root/default.custom.yaml"
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class CantoneseTrace {
[StructLayout(LayoutKind.Sequential)] public struct T {public int size; public string shared,user,name,code,version,app;public IntPtr modules;public int level;public string log;}
[StructLayout(LayoutKind.Sequential)] public struct I {public IntPtr ptr;public int index;public IntPtr text,comment,res;}
[DllImport("rime.dll")] static extern void RimeSetup(ref T t);
[DllImport("rime.dll")] static extern void RimeInitialize(ref T t);
[DllImport("rime.dll")] static extern bool RimeStartMaintenance(bool full);
[DllImport("rime.dll")] static extern void RimeJoinMaintenanceThread();
[DllImport("rime.dll")] static extern UIntPtr RimeCreateSession();
[DllImport("rime.dll")] static extern bool RimeSelectSchema(UIntPtr id,string schema);
[DllImport("rime.dll")] static extern bool RimeProcessKey(UIntPtr id,int key,int m);
[DllImport("rime.dll")] static extern void RimeClearComposition(UIntPtr id);
[DllImport("rime.dll")] static extern bool RimeCandidateListBegin(UIntPtr id,ref I i);
[DllImport("rime.dll")] static extern bool RimeCandidateListNext(ref I i);
[DllImport("rime.dll")] static extern void RimeCandidateListEnd(ref I i);
[DllImport("rime.dll")] static extern void RimeFinalize();
[DllImport("rime.dll")] static extern bool RimeSelectCandidate(UIntPtr id, UIntPtr index);
[DllImport("rime.dll")] static extern bool RimeCommitComposition(UIntPtr id);
[DllImport("rime.dll")] static extern bool RimeDestroySession(UIntPtr id);
[DllImport("rime.dll")] static extern void RimeSetOption(UIntPtr id,string name,int value);

static int Find(UIntPtr id, string target) {
    var it = new I();
    if (!RimeCandidateListBegin(id, ref it)) return -1;
    try {
        for (int j = 0; j < 80 && RimeCandidateListNext(ref it); j++)
            if (Marshal.PtrToStringUTF8(it.text) == target) return j;
        return -1;
    } finally { RimeCandidateListEnd(ref it); }
}

static string Page(UIntPtr id) {
    var it = new I();
    var items = new System.Collections.Generic.List<string>();
    if (RimeCandidateListBegin(id, ref it)) {
        try {
            while (items.Count < 40 && RimeCandidateListNext(ref it))
                items.Add(Marshal.PtrToStringUTF8(it.text));
        } finally { RimeCandidateListEnd(ref it); }
    }
    return String.Join("|", items);
}

public static void Run(string shared, string path, string cases, bool disable) {
    var t = new T { size=Marshal.SizeOf<T>()-4, shared=shared, user=path,
                    app="rime.test", log="", level=1 };
    RimeSetup(ref t);
    RimeInitialize(ref t);
    try {
        RimeStartMaintenance(true);
        RimeJoinMaintenanceThread();
        foreach (string line in System.IO.File.ReadLines(cases)) {
            var a = line.Split(' ');
            if (a.Length != 4) throw new ArgumentException(line);
            var id = RimeCreateSession();
            try {
                if (!RimeSelectSchema(id, "jyut6ping3"))
                    throw new Exception("Could not select jyut6ping3");
                RimeSetOption(id, "no_cantonese_completion", disable ? 1 : 0);
                foreach (char c in a[0]) RimeProcessKey(id,c,0);
                int found = Find(id,a[1]);
                if (found < 0 || !RimeSelectCandidate(id,(UIntPtr)found)) {
                    Console.WriteLine(line+" SKIP");
                    continue;
                }
                RimeCommitComposition(id);
                Console.Write(line);
                foreach (char c in a[2]) {
                    RimeProcessKey(id,c,0);
                    Console.Write("\t"+Page(id));
                }
                Console.WriteLine();
            } finally { RimeDestroySession(id); }
        }
    } finally { RimeFinalize(); }
}
}
"@
[CantoneseTrace]::Run($shared, $root, (Resolve-Path $Cases).Path, $DisableCompletion.IsPresent)
