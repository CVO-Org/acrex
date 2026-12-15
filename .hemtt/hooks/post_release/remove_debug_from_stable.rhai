// The debug addon is only for DEV builds. A stable build (_DEV_VERSION_ 0, set by
// .hemtt/scripts/set_RELEASE_VERSION_STABLE.rhai) leaves its PBO and signature out of .hemttout/release, the folder
// the release workflow uploads. Nothing in the project folder is touched.
// Only here: HEMTT signs after post_build and reads every PBO again after pre_release, and stops when one is gone
let flag = HEMTT_RFS.join("addons").join("main").join("debug_mode.hpp").open_file().read();

if flag.contains("_DEV_VERSION_ 0") {
    let removed = 0;
    for file in HEMTT_OUT.join("addons").list() {
        let name = file.file_name();
        if name.contains("_debug.pbo") {
            file.remove_file();
            if !name.contains(".bisign") { removed += 1; }
        }
    }
    if removed != 1 {
        fatal("stable build: expected one debug PBO to remove, found " + removed);
    }
    print("stable build: debug addon left out of .hemttout/release (a zip made by HEMTT itself still has it)");
}
