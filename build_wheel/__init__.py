# Copyright (C) 2026 Mohamed Gaber <me@donn.website>
#
# Adapted from Yosys
#
# Copyright (C) 2026 Catherine <whitequark@whitequark.org>
#
# Permission to use, copy, modify, and/or distribute this software for any
# purpose with or without fee is hereby granted, provided that the above
# copyright notice and this permission notice appear in all copies.
#
# THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES
# WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF
# MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR
# ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES
# WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN
# ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF
# OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.
import os
import pathlib
import platform
import re
import subprocess
import sysconfig
import tarfile
from email.message import EmailMessage
from email.policy import EmailPolicy
from pathlib import Path

from wheel.wheelfile import WheelFile

__fault_root__ = Path(__file__).resolve().parents[1]
main_swift = __fault_root__ / "Sources" / "Fault" / "Entries" / "main.swift"

PROJECT_NAME = "fault_dft"
fault_version_rx = re.compile(r"let VERSION\s*=\s*\"([\w\-\+\.]+)\"")

PROJECT_VERSION = None
with main_swift.open(encoding="utf8") as f:
    for line in f:
        if match := fault_version_rx.search(line):
            PROJECT_VERSION = match[1]
            break
assert PROJECT_VERSION is not None, f"no version found in {main_swift}"

DIST_NAME = f"{PROJECT_NAME}-{PROJECT_VERSION}"

ENTRY_POINTS = """
[console_scripts]
fault = fault.__main__:exec_fault
"""

PLATFORM_TAG_RAW = sysconfig.get_platform()
PLATFORM_TAG = (
    PLATFORM_TAG_RAW.lower().replace("-", "_").replace(".", "_").replace(" ", "_")
)
COMPAT_TAG = f"py3-none-{PLATFORM_TAG}"


def make_message(headers, payload=None):
    msg = EmailMessage(policy=EmailPolicy(max_line_length=0))
    for name, value in headers:
        if isinstance(value, list):
            for value_part in value:
                msg[name] = value_part
        else:
            msg[name] = value
    if payload:
        msg.set_payload(payload)
    return bytes(msg)


def build_sdist(sdist_dir, config_settings=None):
    sdist_filename = f"{DIST_NAME}.tar.gz"

    with tarfile.open(
        pathlib.Path(sdist_dir) / sdist_filename,
        "w:gz",
        format=tarfile.PAX_FORMAT,
    ) as sdist:

        def add(path):
            sdist.add(path, f"{DIST_NAME}/{path}")

        add("build_wheel")
        add("docs")
        add("fault")
        add("Sources")
        add("Tech")
        add("Tests")
        add(".swift-version")
        add("License")
        add("Package.swift")
        add("Package.resolved")
        add("OSAcknowledgements")
        add("pyproject.toml")
        add("Readme.md")

    return sdist_filename


def get_metadata_files():
    with open("Readme.md", "rb") as readme:
        long_description = readme.read()

    return {
        "WHEEL": make_message(
            [
                ("Wheel-Version", "1.0"),
                ("Generator", "custom Fault build backend"),
                ("Root-Is-Purelib", "false"),
                ("Tag", [COMPAT_TAG]),
            ]
        ),
        "METADATA": make_message(
            [
                ("Metadata-Version", "2.4"),
                ("Name", PROJECT_NAME),
                ("Version", PROJECT_VERSION),
                ("Summary", "Open source DFT toolchain"),
                ("Description-Content-Type", "text/markdown"),
                ("Requires-Python", ">=3.10"),
                ("Requires-Dist", "pyverilog"),
                ("Requires-Dist", "nl2bench (>=0.14.0)"),
                ("Requires-Dist", "pyosys (==0.71.*)"),
                ("Requires-Dist", "find_libpython"),
            ],
            long_description,
        ),
        "entry_points.txt": ENTRY_POINTS.encode("utf8"),
    }


def prepare_metadata_for_build_wheel(metadata_directory, config_settings=None):
    os.mkdir(f"{metadata_directory}/{DIST_NAME}.dist-info")

    for filename, contents in get_metadata_files().items():
        with open(f"{metadata_directory}/{DIST_NAME}.dist-info/{filename}", "wb") as f:
            f.write(contents)

    return f"{DIST_NAME}.dist-info"


def build_wheel(wheel_dir, config_settings=None, metadata_directory=None):
    wheel_filename = f"{DIST_NAME}-{COMPAT_TAG}.whl"

    with WheelFile(pathlib.Path(wheel_dir) / wheel_filename, "w") as wheel:
        for filename, contents in get_metadata_files().items():
            wheel.writestr(f"{DIST_NAME}.dist-info/{filename}", contents)

        wheel.write("fault/__main__.py")

        subprocess.check_call(
            [
                "swift",
                "build",
                "-c",
                "release",
                *(["--static-swift-stdlib"] * (platform.system() != "Darwin")),
                "--product",
                "fault",
            ]
        )

        wheel.write(".build/release/fault", "fault/fault.exe")

    return wheel_filename
