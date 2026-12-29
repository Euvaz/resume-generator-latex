# Resume Generator

Resume Generator builds tailored resumes and cover letters from LaTeX templates and encrypted content.
Each job application needs only one small file, because everything else comes from a shared base.

- **Private content in a public repository:** [SOPS](https://github.com/getsops/sops) and [age](https://github.com/FiloSottile/age) encrypt the resume text.
  Decrypted files stay in memory during a build.
- **Reproducible builds:** The `Containerfile` pins TeX Live, the fonts, SOPS, and `yq` to exact versions, and pins every base image by digest.
- **Offline rendering:** The container needs no network access to generate a PDF.
- **Continuous integration:** GitHub Actions lints the repository and builds every PDF for each pull request.
  The PDFs contain personal details, so the workflows never publish them.

## Overview

- [How it works](#how-it-works)
- [Usage](#usage)
- [Tailoring an application](#tailoring-an-application)
- [Using your own content](#using-your-own-content)
- [Automation](#automation)
- [Repository structure](#repository-structure)

## How it works

For every combination of template (`doc/`) and application (`pre/`), `gen.sh` joins three parts into one LaTeX file:

1. The base macros in `def/Default.sops.yaml` (e.g., name, experience, and skills).
2. The application macros in `pre/<application>.sops.yaml` (e.g., the company and the hiring manager).
3. The template in `doc/`, which arranges the macros on the page.

XeLaTeX then compiles each file to `out/pdf/<application>-<template>.pdf`.

## Usage

Only Podman and the age private key are required on the host.

Build the image:

```shell
podman build -t resume-generator .
```

Generate every PDF:

```shell
podman run --rm -i --network none -v "$PWD:/src:Z" resume-generator < ~/.config/age/keys.txt
```

The key is read from standard input and is never written to the repository.

## Tailoring an application

Create `pre/<application>.sops.yaml` with the `sops` command, which encrypts the file when you save it:

```shell
sops pre/<application>.sops.yaml
```

Define the macros under one `macros` key.
Use `\providecommand` for a new macro, and `\renewcommand` to replace a base macro:

```yaml
macros: |
  \renewcommand{\appheadline}{Platform Engineer}
```

## Using your own content

1. Replace the age recipients in `.sops.yaml` with your own public key.
2. Replace `def/Default.sops.yaml` and `pre/Default.sops.yaml` with your own macros.
   The unencrypted `def/Example.sops.yaml` shows the format.
3. Change the templates in `doc/` if you want a different layout.

## Automation

The workflows require one repository secret:

| Name             | Description                           | Example              |
|------------------|---------------------------------------|----------------------|
| `AGE_SECRET_KEY` | Age private key that decrypts content | `AGE-SECRET-KEY-...` |

## Repository structure

```text
def/           # Base macros, shared by every application
doc/           # LaTeX templates
pre/           # Macros for each application
out/pdf/       # Generated PDFs, ignored by Git
gen.sh         # Joins the macros and templates
build.sh       # Decrypts, generates, and compiles inside the container
Containerfile  # Pinned build environment
```
