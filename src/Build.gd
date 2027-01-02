class_name Build
## The build's own number, in one place.
##
## It used to live in three places that disagreed: project.godot still said 2.1.0, the export
## preset said 2.2.0 / code 221, and the release tag said 2.2.2 - and two tests pinned 2.1.0, so
## bumping the version turned the suite red and the number stayed stale. The tests now read this
## constant and check the other two files agree with it, so a bump is one edit plus the two files
## it has to match, and the three can never quietly drift apart again.
##
## Bump this, project.godot's application/config/version and export_presets.cfg's version/name and
## version/code together, in the same PR that the release tag is cut from.
const VERSION := "2.2.20"
const CODE := 2220
