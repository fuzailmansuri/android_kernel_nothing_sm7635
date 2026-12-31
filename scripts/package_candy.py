import argparse
import hashlib
from pathlib import Path
import zipfile


def package_kernel(image_path, output_path, template_path):
    image_data = image_path.read_bytes()
    if len(image_data) < 64 or image_data[56:60] != b"ARM\x64":
        raise ValueError("Expected an uncompressed ARM64 kernel Image")
    if output_path.resolve() in (image_path.resolve(), template_path.resolve()):
        raise ValueError("Output must not overwrite the Image or template")
    with zipfile.ZipFile(template_path) as template:
        entries = template.infolist()
        names = [entry.filename for entry in entries]
        required = {"anykernel.sh", "META-INF/com/google/android/update-binary",
                    "tools/ak3-core.sh", "tools/magiskboot", "banner", "LICENSE"}
        if not required.issubset(names) or "Image" in names or len(names) != len(set(names)):
            raise ValueError("Invalid AnyKernel3 template")
        output_path.parent.mkdir(parents=True, exist_ok=True)
        with zipfile.ZipFile(output_path, "w", compression=zipfile.ZIP_DEFLATED,
                             compresslevel=9) as output:
            for entry in entries:
                output.writestr(entry, template.read(entry.filename))
                if entry.filename == "anykernel.sh":
                    image_entry = zipfile.ZipInfo("Image", date_time=entry.date_time)
                    image_entry.create_system = 3
                    image_entry.external_attr = 0o100644 << 16
                    output.writestr(image_entry, image_data, compress_type=zipfile.ZIP_DEFLATED,
                                    compresslevel=9)
    with zipfile.ZipFile(output_path) as output:
        if set(output.namelist()) != set(names) | {"Image"} or output.testzip() is not None:
            raise ValueError("Output archive verification failed")
    digest = hashlib.sha256(output_path.read_bytes()).hexdigest()
    output_path.with_name(output_path.name + ".sha256").write_text(
        f"{digest}  {output_path.name}\n", encoding="ascii")
    return digest


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("image", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--template", type=Path, default=Path(__file__).resolve().parents[1]
                        / ".github/candy/anykernel-template.zip")
    arguments = parser.parse_args()
    digest = package_kernel(arguments.image, arguments.output, arguments.template)
    print(f"{arguments.output}: {digest}")


if __name__ == "__main__":
    main()
