from pathlib import Path
import xml.etree.ElementTree as ET


ANDROID_NS = "http://schemas.android.com/apk/res/android"
ET.register_namespace("android", ANDROID_NS)


def _add_permission(manifest: ET.Element, permission: str) -> None:
    name_attribute = f"{{{ANDROID_NS}}}name"
    if any(item.get(name_attribute) == permission for item in manifest):
        return
    ET.SubElement(
        manifest,
        "uses-permission",
        {name_attribute: permission},
    )


def configure_manifest(path: Path) -> None:
    tree = ET.parse(path)
    manifest = tree.getroot()
    name_attribute = f"{{{ANDROID_NS}}}name"
    _add_permission(manifest, "android.permission.POST_NOTIFICATIONS")
    _add_permission(manifest, "android.permission.RECEIVE_BOOT_COMPLETED")

    application = manifest.find("application")
    if application is None:
        raise RuntimeError(f"Android application element not found in {path}")

    receiver_names = {
        "com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver",
        "com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver",
    }
    existing = {
        receiver.get(name_attribute)
        for receiver in application.findall("receiver")
    }
    for receiver_name in receiver_names - existing:
        receiver = ET.SubElement(
            application,
            "receiver",
            {
                name_attribute: receiver_name,
                f"{{{ANDROID_NS}}}enabled": "true",
                f"{{{ANDROID_NS}}}exported": "false",
            },
        )
        if receiver_name.endswith("ScheduledNotificationBootReceiver"):
            intent_filter = ET.SubElement(receiver, "intent-filter")
            for action in (
                "android.intent.action.BOOT_COMPLETED",
                "android.intent.action.MY_PACKAGE_REPLACED",
                "android.intent.action.QUICKBOOT_POWERON",
            ):
                ET.SubElement(
                    intent_filter,
                    "action",
                    {name_attribute: action},
                )

    ET.indent(tree, space="    ")
    tree.write(path, encoding="utf-8", xml_declaration=True)


def configure_gradle(path: Path) -> None:
    source = path.read_text(encoding="utf-8")
    if path.suffix == ".kts":
        if "isCoreLibraryDesugaringEnabled = true" not in source:
            marker = "compileOptions {"
            if marker not in source:
                raise RuntimeError(f"Android compileOptions block not found in {path}")
            source = source.replace(
                marker,
                f"{marker}\n        isCoreLibraryDesugaringEnabled = true",
                1,
            )
        dependency = (
            'coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")'
        )
        if dependency not in source:
            source += f"\n\ndependencies {{\n    {dependency}\n}}\n"
    else:
        if "coreLibraryDesugaringEnabled true" not in source:
            marker = "compileOptions {"
            if marker not in source:
                raise RuntimeError(f"Android compileOptions block not found in {path}")
            source = source.replace(
                marker,
                f"{marker}\n        coreLibraryDesugaringEnabled true",
                1,
            )
        dependency = (
            "coreLibraryDesugaring "
            "'com.android.tools:desugar_jdk_libs:2.1.4'"
        )
        if dependency not in source:
            source += f"\n\ndependencies {{\n    {dependency}\n}}\n"
    path.write_text(source, encoding="utf-8")


def main() -> None:
    root = Path(__file__).resolve().parents[1]
    android = root / "android"
    manifest = android / "app" / "src" / "main" / "AndroidManifest.xml"
    app_gradle = android / "app" / "build.gradle.kts"
    if not app_gradle.exists():
        app_gradle = android / "app" / "build.gradle"
    if not manifest.exists() or not app_gradle.exists():
        raise RuntimeError(
            "Run flutter create --platforms=android before configuring the runner."
        )
    configure_manifest(manifest)
    configure_gradle(app_gradle)


if __name__ == "__main__":
    main()
