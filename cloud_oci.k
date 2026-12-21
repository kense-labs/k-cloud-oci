namespace cloud_oci;
import std;
import os;
import .internal.oci_val;
fn decode(p: oci_val::Pool&, text: const u8[:]) -> i64 {
    if text.len == 0 || text.len > 1048576 || contains(text, 0) { return -1; }
    var level = 0; var quoted = false; var escape = false;
    for c in text {
        if quoted { if escape { escape = false; } else if c == 92 { escape = true; } else if c == 34 { quoted = false; } else if c < 32 { return -1; } }
        else if c == 34 { quoted = true; } else if c == 123 || c == 91 { level += 1; if level > 64 { return -1; } }
        else if c == 125 || c == 93 { level -= 1; if level < 0 { return -1; } }
    }
    if level != 0 || quoted { return -1; }
    let root, err = oci_val::parse_json(p, text); return root;
}
struct Bundle { uid: i64 = 0, gid: i64 = 0, argc: i64 = 0, spaces: i64 = 0, }
inline fn oci_diagnostic(rc: i64) -> const u8[:] {
    if rc == 0 { return "ok"; } if rc == 1 { return "unsupported OCI profile"; } if rc == 2 { return "invalid process"; } if rc == 3 { return "invalid namespace set"; } if rc == 4 { return "bundle filesystem error"; } return "deadline expired";
}
inline fn absolute(s: const u8[:]) -> bool {
    if s == "/" { return true; } if !starts_with(s, "/") || contains(s, 0) { return false; }
    for part in split(s[1..], 47) { if part.len == 0 || part == "." || part == ".." { return false; } } return !ends_with(s, "/");
}
inline fn number(p: const oci_val::Pool&, id: i64) -> i64 {
    if id < 0 || p.vals[id].kind != oci_val::KIND_INT || p.vals[id].ival > 4294967295 { return -1; } return p.vals[id].ival;
}
fn validate_bundle(text: const u8[:], out: Bundle&) -> i64 {
    var p = oci_val::Pool { .. }; let root = decode(p, text); let ver = oci_val::obj_get_str(p, root, "ociVersion");
    if (ver != "1.1.0" && ver != "1.2.0") || oci_val::obj_get_str(p, oci_val::obj_get(p, root, "root"), "path") != "rootfs" || oci_val::obj_has(p, root, "hooks") { return 1; }
    let proc = oci_val::obj_get(p, root, "process"); let user = oci_val::obj_get(p, proc, "user"); let args = oci_val::obj_get(p, proc, "args");
    let uid = number(p, oci_val::obj_get(p, user, "uid")); let gid = number(p, oci_val::obj_get(p, user, "gid")); let argc = oci_val::arr_len(p, args);
    if uid < 0 || gid < 0 || argc < 1 || argc > 4096 || !absolute(oci_val::obj_get_str(p, proc, "cwd")) { return 2; }
    for i in argc { let a = oci_val::arr_get(p, args, i); let s = oci_val::as_str(p, a); if p.vals[a].kind != oci_val::KIND_STR || contains(s, 0) || (i == 0 && s.len == 0) { return 2; } }
    let env = oci_val::obj_get(p, proc, "env"); if env >= 0 && p.vals[env].kind != oci_val::KIND_ARR { return 2; }
    for i in oci_val::arr_len(p, env) { let s = oci_val::as_str(p, oci_val::arr_get(p, env, i)); if contains(s, 0) || find(s, "=") <= 0 { return 2; } }
    let ns = oci_val::obj_get(p, oci_val::obj_get(p, root, "linux"), "namespaces"); let count = oci_val::arr_len(p, ns);
    let types = ["pid", "mount", "network", "ipc", "uts", "cgroup"]; var seen = [false, false, false, false, false, false];
    if count < 2 || count > 6 { return 3; }
    for i in count {
        let obj = oci_val::arr_get(p, ns, i); let name = oci_val::obj_get_str(p, obj, "type"); var found = false;
        if oci_val::obj_has(p, obj, "path") { return 3; }
        for j in 6 { if name == types[j] { if seen[j] { return 3; } seen[j] = true; found = true; } }
        if !found { return 3; }
    }
    if !seen[0] || !seen[1] { return 3; }
    out = Bundle { uid, gid, argc, count }; return 0;
}
// Single writer, trusted parent. Deadline gates publication, never interrupts rename.
fn install(dir: const u8[:], text: const u8[:], deadline: i64, out: Bundle&, changed: bool&) -> i64 {
    var tmp = Bundle { .. }; let rc = validate_bundle(text, tmp); if rc != 0 { return rc; }
    if clock_ns() >= deadline { return 5; }
    if contains(dir, 0) || stat_kind(dir, false) != 2 || stat_kind(str(dir, "/rootfs"), false) != 2 { return 4; }
    let file = str(dir, "/config.json"); let kind = stat_kind(file, false); var old = str("");
    if kind != 0 && (kind != 1 || stat_size(file, false) > 1048576 || !read_file(file, old)) { return 4; }
    let diff = old[..] != text; if clock_ns() >= deadline { return 5; }
    if diff && !write_file_atomic(file, text) { return 4; }
    out = tmp; changed = diff; return 0;
}
