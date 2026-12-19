from importlib.metadata import version

from sample_app_template import __version__, greeting


def test_greeting() -> None:
    assert greeting() == "Hello from sample-app-template!"


def test_version_is_available() -> None:
    assert __version__ == version("sample-app-template")
