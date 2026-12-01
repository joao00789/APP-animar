from pathlib import Path

# App module lint config
for path in [Path('android/app/build.gradle.kts'), Path('android/app/build.gradle')]:
    if not path.exists():
        continue
    s = path.read_text()
    if 'checkReleaseBuilds' not in s:
        if path.suffix == '.kts':
            s = s.replace('android {', """android {
    lint {
        checkReleaseBuilds = false
        abortOnError = false
    }""", 1)
        else:
            s = s.replace('android {', """android {
    lintOptions {
        checkReleaseBuilds false
        abortOnError false
    }""", 1)
        path.write_text(s)
        print('patched', path)

# Disable lintVital tasks in all modules (dependency lint crash workaround)
for path in [Path('android/build.gradle.kts'), Path('android/build.gradle')]:
    if not path.exists():
        continue
    s = path.read_text()
    if 'lintVital' in s:
        continue
    block_kts = """

subprojects {
    tasks.configureEach {
        if (name.startsWith("lintVital")) {
            enabled = false
        }
    }
}
"""
    block_groovy = """

subprojects {
    tasks.configureEach { task ->
        if (task.name.startsWith("lintVital")) {
            task.enabled = false
        }
    }
}
"""
    path.write_text(s + (block_kts if path.suffix == '.kts' else block_groovy))
    print('patched root', path)

gp = Path('android/gradle.properties')
if gp.exists():
    t = gp.read_text()
    if 'android.enableLintVital' not in t:
        gp.write_text(t.rstrip() + '\nandroid.enableLintVital=false\n')
        print('patched gradle.properties')
