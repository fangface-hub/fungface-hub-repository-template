from importlib.metadata import version
from pathlib import Path
import tomllib

from sample_app_template.app import greeting


def test_greeting() -> None:
    assert greeting() == "Hello from sample-app-template!"


def test_version_is_available() -> None:
    project_path = Path(__file__).resolve().parents[1] / "pyproject.toml"
    project = tomllib.loads(project_path.read_text(encoding="utf-8"))
    assert version("sample-app-template") == project["project"]["version"]
