# fungface-hub repository template

Python アプリケーション向けのテンプレートです。`uv` による依存関係管理、wheel のビルドと PyPI/TestPyPI 公開、Nuitka による Windows 実行ファイル作成、MSIX パッケージとコード署名の例を含みます。ビルドやテストのコマンドは `scripts/` にまとめており、ローカルでも実行できます。ここにある名前、Publisher、バージョン、署名設定はすべてサンプル値です。利用時にプロジェクト固有の値へ置き換えてください。

## ディレクトリ構成

```text
.github/workflows/       CI、公開、API ドキュメント、Windows MSIX のワークフロー
.vscode/                 VS Code の Python / pytest 設定
docs/                    Sphinx による API ドキュメント
packaging/msix/          MSIX マニフェストと固定 PNG アイコン
scripts/                 ローカルと Actions で共用するコマンド
src/sample_app_template/ Python パッケージ（処理は app.py）
tests/                   pytest テスト
pyproject.toml            プロジェクト設定、バージョン、依存グループ、wheel 設定
uv.lock                   ロックファイル
```

## 開発とバージョン管理

Python 3.11 以降と [uv](https://docs.astral.sh/uv/) を用意します。Linux/macOS では `scripts/` のシェルスクリプトを、Windows では PowerShell スクリプトを実行してください。

```sh
uv sync --group dev
bash scripts/test.sh
bash scripts/build-wheel.sh
```

依存関係を変更したら `uv lock` を実行して `uv.lock` を更新し、`uv sync --locked` で再現性を確認します。バージョンは `pyproject.toml` の `[project].version` が唯一のソースです。リリースでは次のスクリプトで major / minor / patch を更新してください。スクリプトはアプリのバージョンに加えて MSIX マニフェストと出力名も更新します。

```powershell
./scripts/windows/bump_major.ps1
./scripts/windows/bump_minor.ps1
./scripts/windows/bump_patch.ps1
```

major の更新は minor と patch を、minor の更新は patch を 0 に戻します。バージョン更新後はテストを実行してください。

VS Code は `.vscode/settings.json` を読み込み、`.venv` の Python と `tests/` の pytest を使います。新しい統合ターミナルでは `.venv` が自動で有効になり、実行とデバッグは Run and Debug から `Python: Run sample_app_template` を選択します。事前に `uv sync --group dev` を実行してください。

## パッケージの使い方

`greeting` はパッケージ直下から import できます。

```python
from sample_app_template import greeting

print(greeting())
```

`greeting()` は `"Hello from sample-app-template!"` を返します。アプリケーションとして実行する場合は `python -m sample_app_template` を使います。

## API ドキュメント

[API ドキュメント](https://fangface-hub.github.io/fungface-hub-repository-template/)では、公開 API のリファレンスを参照でき、PDF もダウンロードできます。

GitHub Release の公開時に、リリースタグのソースから Sphinx で HTML と PDF を生成し、GitHub Pages に公開します。`API documentation` ワークフローは手動でも実行できます。リポジトリの Settings > Pages で Source を **GitHub Actions** に設定してください。`pyproject.toml` の `[project.urls]` に設定した Documentation URL は、パッケージ公開時に PyPI のプロジェクトページに表示されます。テンプレートを利用する際は README と `pyproject.toml` の URL、`docs/conf.py` と `docs/index.rst` のプロジェクト名や公開 API を変更してください。

### ローカルでの生成手順

1. Python 3.11 以降、`uv`、`latexmk`、LaTeX パッケージとフォントを用意します。Linux / macOS では `make` も必要です。例えば Ubuntu では、Python と uv に加えて次のパッケージをインストールします。

   ```bash
   sudo apt-get update
   sudo apt-get install -y make latexmk texlive-latex-recommended texlive-latex-extra texlive-fonts-recommended texlive-plain-generic
   ```

2. リポジトリのルートで、使用する OS のコマンドを実行します。uv が `uv.lock` と `docs` 依存グループに従って Sphinx を用意し、HTML と PDF の両方を生成します。Sphinx の警告はエラーとして扱われます。

   Linux / macOS:

   ```bash
   bash docs/build.sh
   ```

   Windows（PowerShell）:

   ```powershell
   ./docs/build.ps1
   ```

3. `docs/_build/html/index.html` をブラウザーで開きます。PDF は同じディレクトリの `sample-app-template.pdf` に生成されます。

## wheel のビルドと公開

wheel のみをビルドするコマンドは以下です。

```bash
bash scripts/build-wheel.sh
```

Windows では PowerShell から実行します。

```powershell
./scripts/windows/build-wheel.ps1
```

Actions の `Publish Python package` は手動起動のみです。`testpypi` または `pypi` を選択すると、wheel をビルドし、対応する GitHub Environment を使って Trusted Publishing（OIDC）で公開します。API トークンや GitHub Secrets は不要です。

事前に [TestPyPI](https://test.pypi.org/) と [PyPI](https://pypi.org/) のそれぞれで、対象プロジェクトの Trusted Publisher を登録してください。未公開プロジェクトでは pending publisher を登録します。GitHub の所有者名、リポジトリ名、ワークフローファイル名 `publish.yml`、環境名（TestPyPI は `testpypi`、PyPI は `pypi`）を指定します。テンプレートから作成したリポジトリでは、その所有者名とリポジトリ名を登録してください。詳細は [Trusted Publisher の登録手順](https://docs.pypi.org/trusted-publishers/adding-a-publisher/)を参照してください。本番用の GitHub Environment `pypi` には承認ルールを設定することを推奨します。ローカルでビルドした wheel は `dist/wheels/` に出力されます。

## Windows MSIX と署名

MSIX のビルドには Windows x64、PowerShell 7、64-bit CPython 3.14（pip を含む）、Visual Studio 2022 または Build Tools 2022 の MSVC C++ コンパイラーが必要です。MSIX 専用の `.venv-msix` には Python 3.14 と Nuitka 4.4.4 を使います。Python、PowerShell、MSVC 自体は事前に用意してください。MSVC のオフライン導入には Visual Studio Build Tools のオフラインレイアウトが必要です。

まず、対象と同じ Windows x64 / Python 3.14 環境で、インターネットに接続して資材を取得します。Windows SDK の完全なオフラインレイアウト、Dependency Walker、Nuitka とアプリケーションおよびその依存パッケージの wheel が `downloads/msix/` に保存されます。SDK の取得には時間とディスク容量が必要です。

```powershell
./scripts/windows/download-packaging-tools.ps1
```

次に `downloads/msix/` をディレクトリ構造ごとオフライン環境の同じ場所にコピーし、管理者権限の PowerShell で SDK をインストールします。その後、ビルドを行うユーザーで Nuitka をインストールし、ビルドします。各スクリプトの `-DownloadRoot` で保存先を変更できます。SDK のダウンロード URL は取得スクリプトの `-InstallerUrl` で変更できます。

```powershell
./scripts/windows/install-packaging-tools.ps1
./scripts/windows/install-nuitka.ps1
./scripts/windows/build-msix.ps1
```

### MSIX 用 Python の互換性チェック

`scripts/windows/msix-python.ps1` は、`download-packaging-tools.ps1` と
`install-nuitka.ps1` が共有するヘルパースクリプトです。MSIX パッケージングで
必要な「Windows x64 上の 64-bit CPython 3.14」であることを検証します。

- `-Python py` を指定した場合（既定）は、`py -3.14-64` を使います。
- `-Python "C:\path\to\python.exe"` のように実行ファイルを指定した場合は、
  指定されたインタープリターを検証します。
- CPython 3.14 の Windows 64-bit 実行環境でなければエラーを発生させ、
  資材取得や `.venv-msix` の作成を続行しません。

このスクリプトは単独でパッケージを作成したり、Python をインストールしたり
しません。環境の検証と、各スクリプトへ渡す Python ランチャー引数の提供に
限定されています。

既定では `py -3.14-64` を使います。Python ランチャーを使わない場合、取得時と導入時に `-Python "C:\path\to\python.exe"` を指定してください。オフライン導入ではローカル wheel のみを使用し、ビルドでは MSVC と取得済み Dependency Walker を使います。旧バージョンの資材や仮想環境を使用している場合、またはプロジェクトや依存関係を変更した場合は、新しい空の `-DownloadRoot` に資材を取得し直してから導入してください。取得済み wheel との混在を防ぐため、空でない wheel ディレクトリには取得できません。wheel の依存関係は取得時に解決され、`uv.lock` に固定された開発環境とは別です。

MSIX を署名せずに作る場合はここまでで完了です。署名する場合は、証明書プロバイダーから取得した PFX をローカルに安全に保存し、パスワードを環境変数に設定して署名スクリプトを実行します。秘密鍵や PFX をリポジトリへコミットしないでください。

```powershell
$env:SIGNING_CERTIFICATE_PASSWORD = "<PFX password>"
./scripts/windows/sign-msix.ps1 `
  -MsixPath "dist/SampleApp_<version>_x64.msix" `
  -CertificatePath "C:\secure\sample-signing.pfx"
```

署名スクリプトは PFX を現在のユーザーの証明書ストアへ一時インポートし、証明書の Publisher が MSIX マニフェストと一致することを確認してから署名します。署名と検証の後、証明書はストアから削除されます。自己署名証明書はローカル検証専用で、一般ユーザーへの配布には信頼されたコード署名証明書を使用してください。`windows-msix` GitHub Environment の secrets に `SIGNING_CERTIFICATE_BASE64` と `SIGNING_CERTIFICATE_PASSWORD` を設定し、`Build Windows MSIX` を `sign` 有効で手動起動すると、PFX を一時ファイルに復元して署名します。署名済みまたは未署名の MSIX は Actions artifact `sample-app-msix` として保存され、ローカルでは `dist/` に出力されます。

パッケージ ID、Publisher、表示名、アイコン、バージョンはサンプルです。実際の署名証明書の Publisher と MSIX マニフェストの `Publisher` を一致させ、配布前にすべてのダミー値およびプレースホルダー画像を変更してください。

MSIX アイコンは `packaging/msix/Assets/` の固定 PNG です。配布用の画像へ差し替える場合は、各ファイル名と次の寸法を維持してください。

- `StoreLogo.png`: 50 x 50
- `Square44x44Logo.png`: 44 x 44
- `Square150x150Logo.png`: 150 x 150
- `Wide310x150Logo.png`: 310 x 150
