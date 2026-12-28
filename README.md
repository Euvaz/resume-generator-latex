# Resume Generator

I developed a specialized solution for version-controlling my resume, aiming to generate a unique version for each job application using a customizable template without the need to manually create a new file for each implementation. Furthermore, I sought to automate the process of delivering these templates and add linting features to ensure consistency and high-quality output.

To achieve this, I created a solution that enables the creation of specific LaTeX templates that can be customized using LaTeX macros. I developed a utility, [gen.sh](https://github.com/Euvaz/Resume-Generator-Latex/blob/master/gen.sh), that performs effective substitution of these macros.

To ensure quality and consistency, [GitHub Actions](https://github.com/features/actions) lints the repository and builds every PDF for each pull request, and again after relevant changes reach the `master` branch.
The PDFs contain personal details, so the workflows never publish them.

## Overview

- [Repository Structure](https://github.com/euvaz/resume-generator-latex#-repository-structure)
- [Usage](https://github.com/euvaz/resume-generator-latex#usage)
    - [Automation](https://github.com/euvaz/resume-generator-latex#automation)
    - [Manual](https://github.com/euvaz/resume-generator-latex#manual)

## 📂 Repository structure

```
def         # TeX files which define base macros
doc         # TeX templates
fonts       # Font directory
out/        # Output directory
├── merge   # Merged TeX files, source files for PDFs
└── pdf     # PDF output
pre         # TeX files which define unique macros
```

## Usage

This project can be utilized in two ways:

1. Automation: GitHub Actions
2. Manual: Building the PDF(s) in a container

### Automation

The workflows require the following repository secret:

| Name           | Description                                   | Example            |
| -------------- | --------------------------------------------- | ------------------ |
| AGE_SECRET_KEY | Age private key for SOPS decryption of macros | AGE-SECRET-KEY-... |

### Manual

The `Containerfile` provides every build dependency, with XeLaTeX, the fonts, SOPS, and `yq` pinned to exact versions.
Only Podman and the age private key are required on the host.

Build the image:

```shell
podman build -t resume-generator .
```

Then generate a PDF in `./out/pdf/` for every combination of template and macro file:

```shell
podman run --rm -i --network none -v "$PWD:/src:Z" resume-generator < ~/.config/age/keys.txt
```

The key is read from standard input, and the decrypted TeX files are held in memory, so neither is written to the repository.
