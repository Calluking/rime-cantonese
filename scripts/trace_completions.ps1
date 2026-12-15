# Run in a fresh 64-bit PowerShell 7 process. Use a new, disposable profile.
param(
    [Parameter(Mandatory)][string]$ProfilePath,
    [string]$Weasel = 'C:\Program Files\Rime\weasel-0.17.4',
    [string]$Cases = "$PSScriptRoot/../extras/context/completion-cases.txt",
    [switch]$DisableCompletion,
    [switch]$Messages,
    [switch]$Phase2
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

public static void Run(string shared, string path, string cases, bool disable, bool messages, bool phase2) {
    var t = new T { size=Marshal.SizeOf<T>()-4, shared=shared, user=path,
                    app="rime.test", log="", level=1 };
    RimeSetup(ref t);
    RimeInitialize(ref t);
    try {
        RimeStartMaintenance(true);
        RimeJoinMaintenanceThread();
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
[CantoneseTrace]::Run($shared, $root, (Resolve-Path $Cases).Path, $DisableCompletion.IsPresent, $Messages.IsPresent, $Phase2.IsPresent)
