import std;
import cloud_oci from "..";
fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}
fn doc(user: const u8[:], cwd: const u8[:], ns: const u8[:], path: const u8[:]) -> u8[>..] {
    return str("{\"ociVersion\":\"1.2.0\",\"root\":{\"path\":\"", path, "\"},\"process\":{\"user\":{\"uid\":", user, ",\"gid\":1},\"args\":[\"/example\",\"check\"],\"cwd\":\"", cwd, "\",\"env\":[\"A=b\"]},\"linux\":{\"namespaces\":[{\"type\":\"mount\"},{\"type\":\"", ns, "\"}]}}");
}
fn main() { var k = 0; let ids = ["0", "4294967295", "-1", "4294967296", "null"]; let paths = ["/", "/app", "a", "/../tmp"]; let kinds = ["pid", "mount", "uts", "bad"];
    for a in 5 { for b in 4 { for c in 4 { for d in 2 {
        var out = cloud_oci::Bundle { uid: 19, .. }; let ok = cloud_oci::validate_bundle(doc(ids[a], paths[b], kinds[c], if d == 0 { "rootfs" } else { "../rootfs" }), out) == 0;
        law(k, a < 2 && b < 2 && c == 0 && d == 0, ok, if ok { out.argc == 2 && out.spaces == 2 && out.gid == 1 && out.uid == (if a == 0 { 0 } else { 4294967295 }) } else { out.uid == 19 && out.argc == 0 }); k += 1;
    } } } } }
