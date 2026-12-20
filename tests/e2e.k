import std;
import cloud_oci from "..";
import cloud_oci.internal.oci_val;
import os;
fn doc(user: const u8[:], cwd: const u8[:], ns: const u8[:], path: const u8[:]) -> u8[>..] {
    return str("{\"ociVersion\":\"1.2.0\",\"root\":{\"path\":\"", path, "\"},\"process\":{\"user\":{\"uid\":", user, ",\"gid\":1},\"args\":[\"/example\",\"check\"],\"cwd\":\"", cwd, "\",\"env\":[\"A=b\"]},\"linux\":{\"namespaces\":[{\"type\":\"mount\"},{\"type\":\"", ns, "\"}]}}");
}
fn main() {
    var base = str(""); assert(temp_dir(base)); let dir = str(base, "/oci-", clock_ns()); assert(make_dir(dir)); defer delete_dir(dir);
    let root = str(dir, "/rootfs"); let file = str(dir, "/config.json"); let good = doc("0", "/", "pid", "rootfs"); let deadline = clock_ns() + 5000000000;
    var b = cloud_oci::Bundle { uid: 9, .. }; var changed = false;
    assert(cloud_oci::install(dir, good, deadline, b, changed) == 4 && b.uid == 9);
    assert(symlink(dir, root) && cloud_oci::install(dir, good, deadline, b, changed) == 4 && delete_file(root));
    assert(make_dir(root)); defer delete_dir(root);
    assert(cloud_oci::install(dir, good, deadline, b, changed) == 0 && changed && b.argc == 2 && b.uid == 0); defer delete_file(file);
    assert(cloud_oci::install(dir, good, deadline, b, changed) == 0 && !changed);
    let next = doc("42", "/srv", "pid", "rootfs");
    assert(cloud_oci::install(dir, next, 0, b, changed) == 5 && !changed && b.uid == 0);
    assert(cloud_oci::install(dir, doc("0", "/", "mount", "rootfs"), deadline, b, changed) == 3);
    var buf = str(""); assert(read_file(file, buf) && buf == good); buf.clear();
    assert(cloud_oci::install(dir, next, deadline, b, changed) == 0 && changed && b.uid == 42 && read_file(file, buf) && buf == next);
    assert(cloud_oci::oci_diagnostic(5) == "deadline expired");
    exercise_val_branches();
    print("E2E OK");
}
fn exercise_val_branches() {
    var vp = oci_val::Pool { .. };
    let rich = "{\"a\":null,\"b\":true,\"c\":false,\"d\":-7,\"e\":1.5,\"f\":1.0,\"g\":[],\"h\":[1,2],\"i\":{},\"s\":\"\\\"\\\\\\/\\b\\f\\n\\r\\t\\u0041\\u00e9\\u4e2d\\uD83D\\uDE00\"}";
    let rid, rerr = oci_val::parse_json(vp, rich);
    assert(rid >= 0 && rerr.len == 0);
    let bads = ["", "\"", "\"\\", "\"\\x\"", "\"\\u12\"", "\"\\uGGGG\"", "\"\x01\"", "{1}", "{\"a\"1}", "{\"a\":1", "{\"a\":1 2}", "{\"a\":@}", "[1", "[1 2]", "[@]", "-", "@", "1 2"];
    for b in bads { let bid, berr = oci_val::parse_json(vp, b); assert(bid < 0 && berr.len > 0); }
    let dup_id, dup_err = oci_val::parse_json(vp, "{\"a\":1,\"a\":2}"); assert(dup_id < 0 && dup_err.len > 0);
    let ksp = oci_val::intern(vp, "a"); oci_val::obj_set_span(vp, rid, ksp, oci_val::new_int(vp, 9));
    let empty_sp = oci_val::intern(vp, ""); assert(empty_sp.len == 0);
    assert(oci_val::as_str(vp, rid).len == 0 && oci_val::as_str(vp, -1).len == 0);
    let harr = oci_val::obj_get(vp, rid, "h");
    assert(oci_val::arr_get(vp, harr, 1) >= 0 && oci_val::arr_get(vp, harr, 99) == -1 && oci_val::arr_get(vp, -1, 0) == -1);
    assert(oci_val::obj_get(vp, -1, "a") == -1);
}
