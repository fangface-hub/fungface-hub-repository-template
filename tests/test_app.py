from importlib.metadata import version
from pathlib import Path
import struct
import tomllib

from sample_app_template.app import greeting


def test_greeting() -> None:
    assert greeting() == "Hello from sample-app-template!"


def test_version_is_available() -> None:
    project_path = Path(__file__).resolve().parents[1] / "pyproject.toml"
    project = tomllib.loads(project_path.read_text(encoding="utf-8"))
    assert version("sample-app-template") == project["project"]["version"]


def test_msix_png_assets_have_expected_dimensions() -> None:
    assets_root = Path(__file__).resolve().parents[1] / "packaging/msix/Assets"
    expected = {
        "StoreLogo.png": (50, 50),
        "Square44x44Logo.png": (44, 44),
        "Square150x150Logo.png": (150, 150),
        "Wide310x150Logo.png": (310, 150),
    }

    for name, dimensions in expected.items():
        data = (assets_root / name).read_bytes()
        assert data[:8] == b"\x89PNG\r\n\x1a\n"
        width, height = struct.unpack(">II", data[16:24])
        assert (width, height) == dimensions
