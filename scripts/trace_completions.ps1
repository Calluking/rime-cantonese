# Run in a fresh 64-bit PowerShell 7 process. Use a new, disposable profile.
param(
    [Parameter(Mandatory)][string]$ProfilePath,
    [string]$Weasel = 'C:\Program Files\Rime\weasel-0.17.4',
    [string]$Cases = "$PSScriptRoot/../extras/context/completion-cases.txt",
    [switch]$DisableCompletion,
    [switch]$Messages,
    [ValidateSet("off","on","grammar","default")][string]$Sentences,
    [switch]$Phase2,
    [ValidateSet("off","on","native")][string]$Learning,
    [switch]$Reverse,
    [switch]$Probe,
    [switch]$Retrain,
    [switch]$TrialProfile
)
$ErrorActionPreference = 'Stop'
$repo = Split-Path $PSScriptRoot
$shared = (Resolve-Path "$Weasel/data").Path
$null = Resolve-Path "$Weasel/rime.dll"
$env:PATH = "$Weasel;$env:PATH"
if ($Sentences -and !$PSBoundParameters.ContainsKey("Cases")) { $Cases = "$PSScriptRoot/../extras/sentences/replay.txt" }
if ($Learning -and !$PSBoundParameters.ContainsKey("Cases")) { $Cases = "$PSScriptRoot/../extras/context/preferences.txt" }
if ($TrialProfile) {
    if (!$Sentences -or !(Test-Path -LiteralPath "$ProfilePath/.synthetic-sentence-test")) {
        throw "Use a disposable sentence test directory only"
    }
    $root = (Resolve-Path $ProfilePath).Path
} elseif ($Probe -or $Retrain) {
    if (!$Learning -or !(Test-Path "$ProfilePath/.synthetic-cantonese-test")) {
        throw "Only reuse a synthetic learning test directory"
    }
    $root = (Resolve-Path $ProfilePath).Path
} else {
    $root = (New-Item -ItemType Directory -Path $ProfilePath).FullName
    Copy-Item "$repo/*.yaml","$repo/essay-cantonese.txt","$repo/opencc","$repo/extras/context/lua","$repo/extras/context/jyut6ping3.custom.yaml" $root -Recurse
    "patch:`n  schema_list:`n    - schema: jyut6ping3" | Set-Content "$root/default.custom.yaml"
    if ($Learning) { New-Item -ItemType File "$root/.synthetic-cantonese-test" | Out-Null }
}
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

[StructLayout(LayoutKind.Sequential)] public struct Commit {public int size; public IntPtr text;}
[DllImport("rime.dll")] static extern bool RimeGetCommit(UIntPtr id,ref Commit c);
[DllImport("rime.dll")] static extern bool RimeFreeCommit(ref Commit c);

static string ReadCommit(UIntPtr id) {
    var cm = new Commit {size=Marshal.SizeOf<Commit>()-4};
    if (!RimeGetCommit(id,ref cm)) throw new Exception("Missing commit");
    try { return Marshal.PtrToStringUTF8(cm.text); }
    finally { RimeFreeCommit(ref cm); }
}

// Probe both spellings, then replay only the chosen path with real key events.
static void Message(UIntPtr id, string[] a) {
    string goal=a[0], done="", actions="", next="";
    int count=0;
    while (done.Length < goal.Length) {
        var rest=goal.Substring(done.Length);
        if (next!="" && rest.StartsWith(next)) {
            RimeProcessKey(id,0xffc3,0);
            if (ReadCommit(id)!=next) throw new Exception("Expected F6 to commit "+next);
            done+=next;
            count++;
            actions+=" F6";
            next="";
            continue;
        }
        var full=String.Concat(a[(done.Length+1)..]);
        string abbr="", best="", keys="", hint="";
        for (int i=done.Length+1; i<a.Length; i++) abbr+=a[i][0];
        int rank=0;
        double score=0;
        foreach (var spelling in new[]{abbr,full}) {
            RimeClearComposition(id);
            string code="";
            foreach (char c in spelling) {
                RimeProcessKey(id,c,0);
                code+=c;
                var it=new I();
                if (!RimeCandidateListBegin(id,ref it)) continue;
                try {
                    for (int j=0; j<40 && RimeCandidateListNext(ref it); j++) {
                        string w=Marshal.PtrToStringUTF8(it.text);
                        if (w.Length==0 || !rest.StartsWith(w)) continue;
                        int limit=spelling==abbr ? w.Length :
                            String.Concat(a[(done.Length+1)..(done.Length+w.Length+1)]).Length;
                        if (code.Length>limit) continue;
                        double ratio=(double)w.Length/(code.Length+1+j/8);
                        if (ratio<score || (ratio==score && w.Length<=best.Length)) continue;
                        score=ratio;
                        keys=code;
                        best=w;
                        rank=j;
                        var comment=Marshal.PtrToStringUTF8(it.comment)??"";
                        hint=comment.Contains("F6→") ? comment.Split("F6→")[1].Trim() : "";
                    }
                } finally { RimeCandidateListEnd(ref it); }
                if (best==rest) break;
            }
            if (best==rest) break;
        }
        RimeClearComposition(id);
        if (best=="") throw new Exception("Unreachable suffix "+rest);
        foreach (char c in keys) RimeProcessKey(id,c,0);
        for (int i=0; i<rank/8; i++) RimeProcessKey(id,0xff56,0);
        RimeProcessKey(id,'1'+rank%8,0);
        if (ReadCommit(id)!=best) throw new Exception("Expected "+best+" for "+keys);
        count+=keys.Length+1+rank/8;
        actions+=" "+keys+"#"+(rank+1);
        done+=best;
        next=hint;
    }
    Console.WriteLine(goal+" "+count+" "+done+actions);
}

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

static void Preferences(string cases, string mode, bool reverse, bool probe) {
    var times = new System.Collections.Generic.List<double>();
    var commits = new System.Collections.Generic.List<double>();
    for (int round=0; round <= (probe ? 0 : 4); round++) {
        foreach (string line in System.IO.File.ReadLines(cases)) {
            var a=line.Split(' ');
            var id=RimeCreateSession();
            try {
                if (!RimeSelectSchema(id,"jyut6ping3")) throw new Exception("schema");
                if (mode=="on") RimeSetOption(id,"cantonese_personal",1);
                if (mode=="native") RimeSetOption(id,"no_cantonese_context",1);
                foreach (char c in a[0]) RimeProcessKey(id,c,0);
                int prior=Find(id,a[1]);
                if (prior<0 || !RimeSelectCandidate(id,(UIntPtr)prior))
                    throw new Exception("Missing setup for "+line);
                RimeCommitComposition(id);
                if (ReadCommit(id)!=a[1]) throw new Exception("Setup mismatch");
                foreach (char c in a[2]) {
                    var timer=System.Diagnostics.Stopwatch.StartNew();
                    RimeProcessKey(id,c,0);
                    var it=new I();
                    if (RimeCandidateListBegin(id,ref it)) {
                        RimeCandidateListNext(ref it);
                        RimeCandidateListEnd(ref it);
                    }
                    times.Add(timer.Elapsed.TotalMilliseconds);
                }
                var target=a[reverse?4:3];
                int rank=Find(id,target);
                Console.WriteLine(round+" "+a[1]+" "+a[2]+" "+target+" "+(rank+1)+" "+Page(id).Split('|')[0]);
                if (rank<0) throw new Exception("Missing target "+target);
                if (!probe && round<4) {
                    var commitTimer=System.Diagnostics.Stopwatch.StartNew();
                    if (!RimeSelectCandidate(id,(UIntPtr)rank)) throw new Exception("selection");
                    RimeCommitComposition(id);
                    if (ReadCommit(id)!=target) throw new Exception("Commit mismatch");
                    commits.Add(commitTimer.Elapsed.TotalMilliseconds);
                } else RimeClearComposition(id);
            } finally { RimeDestroySession(id); }
        }
    }
    commits.Sort();
    if (commits.Count>0) Console.WriteLine("commit p50 "+commits[commits.Count/2]+" p95 "+commits[(int)(0.95*commits.Count)]);
    times.Sort();
    Console.WriteLine("ms p50 "+times[times.Count/2]+" p95 "+times[(int)(0.95*times.Count)]);
}

static void Sentences(string cases, string mode) {
    var times = new System.Collections.Generic.List<double>();
    var cold=System.Diagnostics.Stopwatch.StartNew();
    foreach (string line in System.IO.File.ReadLines(cases)) {
        var a=line.Split(' ');
        var id=RimeCreateSession();
        try {
            if (!RimeSelectSchema(id,"jyut6ping3")) throw new Exception("schema");
            if (mode=="grammar") RimeSetOption(id,"no_cantonese_context",1);
            if (mode!="default") RimeSetOption(id,"cantonese_sentence",mode=="on"?1:0);
            if (cold.IsRunning) {
                cold.Stop();
                Console.WriteLine("setup "+cold.Elapsed.TotalMilliseconds);
            }
            foreach (char c in String.Concat(a[2..])) {
                var timer=System.Diagnostics.Stopwatch.StartNew();
                if (!RimeProcessKey(id,c,0)) throw new Exception("Unexpected key "+c);
                var it=new I();
                if (RimeCandidateListBegin(id,ref it)) {
                    RimeCandidateListNext(ref it);
                    RimeCandidateListEnd(ref it);
                }
                times.Add(timer.Elapsed.TotalMilliseconds);
            }
            Console.WriteLine(a[0]+" "+a[1]+" "+Page(id));
            RimeClearComposition(id);
        } finally { RimeDestroySession(id); }
    }
    times.Sort();
    Console.WriteLine("ms "+times[times.Count/2]+" "+times[(int)(0.95*times.Count)]
        +" peak "+System.Diagnostics.Process.GetCurrentProcess().PeakWorkingSet64);
}

public static void Run(string shared, string path, string cases, bool disable, bool messages, bool phase2, string mode, bool reverse, bool probe, string sentences) {
    var t = new T { size=Marshal.SizeOf<T>()-4, shared=shared, user=path,
                    app="rime.test", log="", level=1 };
    RimeSetup(ref t);
    RimeInitialize(ref t);
    try {
        RimeStartMaintenance(true);
        RimeJoinMaintenanceThread();
        if (!String.IsNullOrEmpty(sentences)) { Sentences(cases, sentences); return; }
        if (!String.IsNullOrEmpty(mode)) { Preferences(cases, mode, reverse, probe); return; }
        foreach (string line in System.IO.File.ReadLines(cases)) {
            var a = line.Split(' ');
            if (messages ? a.Length != a[0].Length + 1 : a.Length != 4) throw new ArgumentException(line);
            var id = RimeCreateSession();
            try {
                if (!RimeSelectSchema(id, "jyut6ping3"))
                    throw new Exception("Could not select jyut6ping3");
                RimeSetOption(id, "no_cantonese_completion", disable ? 1 : 0);
                if (phase2) {
                    foreach (var feature in new[]{"single", "next", "initials"})
                        RimeSetOption(id,"no_cantonese_"+feature,1);
                }
                if (messages) {
                    Message(id, a);
                    continue;
                }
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
[CantoneseTrace]::Run($shared, $root, (Resolve-Path $Cases).Path, $DisableCompletion.IsPresent, $Messages.IsPresent, $Phase2.IsPresent, $Learning, $Reverse.IsPresent, $Probe.IsPresent, $Sentences)
