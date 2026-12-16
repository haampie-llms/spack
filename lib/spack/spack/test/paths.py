# Copyright Spack Project Developers. See COPYRIGHT file for details.
#
# SPDX-License-Identifier: (Apache-2.0 OR MIT)
import os
import pathlib
import subprocess
import sys

import pytest

import spack.paths


def _paths_of(lib_dir: pathlib.Path) -> dict:
    """Import ``spack.paths`` from ``lib_dir`` in a fresh interpreter and return its paths."""
    names = ("prefix", "module_path", "lib_path", "etc_path", "share_path", "sbang_script")
    code = "import spack.paths as p; print(*[getattr(p, n) for n in %r], sep='\\n')" % (names,)
    env = {**os.environ, "PYTHONPATH": str(lib_dir)}
    output = subprocess.check_output([sys.executable, "-c", code], env=env, encoding="utf-8")
    return dict(zip(names, output.splitlines()))


def test_paths_in_source_checkout():
    """In a checkout the prefix is three levels up from the spack package."""
    paths = _paths_of(pathlib.Path(spack.paths.lib_path))
    assert paths["prefix"] == spack.paths.prefix
    assert paths["module_path"] == os.path.join(spack.paths.prefix, "lib", "spack", "spack")
    assert paths["lib_path"] == os.path.join(spack.paths.prefix, "lib", "spack")
    assert paths["etc_path"] == os.path.join(spack.paths.prefix, "etc", "spack")


@pytest.mark.not_on_windows("Creating symlinks requires extra privileges on Windows")
def test_paths_in_wheel(tmp_path: pathlib.Path):
    """A wheel has etc, share and bin in the spack package, which makes the package the prefix."""
    package = tmp_path / "site-packages" / "spack"
    package.mkdir(parents=True)
    for entry in os.scandir(spack.paths.module_path):
        (package / entry.name).symlink_to(entry.path)
    for name in ("etc", "share", "bin"):
        (package / name).symlink_to(os.path.join(spack.paths.prefix, name))

    paths = _paths_of(package.parent)
    assert paths["prefix"] == str(package)
    assert paths["module_path"] == str(package)
    assert paths["lib_path"] == str(package.parent)
    assert paths["etc_path"] == str(package / "etc" / "spack")
    assert paths["share_path"] == str(package / "share" / "spack")
    assert paths["sbang_script"] == str(package / "bin" / "sbang")
