import std;
import cloud_oci from "..";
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
    assert(cloud_oci::oci_diagnostic(5) == "deadline expired"); print("E2E OK");
}
