"""폴더 안의 .md 파일을 찾아 README.md 목차를 갱신한다.

사용법: softeer-wiki 폴더에서  python3 update_readme.py
START와 END 표시 사이만 바뀌고, 나머지 README 내용은 그대로 남는다.
"""
from pathlib import Path
from urllib.parse import quote

ROOT = Path(__file__).resolve().parent
README = ROOT / "README.md"
START, END = "<!-- TOC START -->", "<!-- TOC END -->"

# 폴더 이름: (목차 제목, 최신순 여부). 폴더를 추가하면 여기에도 한 줄 추가한다.
SECTIONS = {
    "retrospective": ("회고", True),
    "til": ("주제별 학습정리", False),
    "missions": ("미션별 정리", False),
}


def title_of(path):
    """문서의 첫 '# 제목'을 쓰고, 없으면 파일 이름을 쓴다."""
    in_code = False
    for line in path.read_text(encoding="utf-8").splitlines():
        if line.startswith("```"):
            in_code = not in_code
        elif not in_code and line.startswith("# ") and line[2:].strip():
            return line[2:].strip()
    return path.stem


def build_toc():
    parts = []
    for folder, (heading, newest_first) in SECTIONS.items():
        files = sorted(
            (
                f for f in (ROOT / folder).rglob("*.md")
                # .venv처럼 점으로 시작하는 폴더 안의 파일은 제외한다
                if not any(p.startswith(".") for p in f.relative_to(ROOT).parts)
            ),
            reverse=newest_first,
        )
        if files:
            links = [
                f"- [{title_of(f)}]({quote(f.relative_to(ROOT).as_posix())})"
                for f in files
            ]
            parts.append(f"## {heading}\n" + "\n".join(links))
    return "\n\n".join(parts)


def main():
    text = README.read_text(encoding="utf-8") if README.exists() else "# Softeer Wiki\n"
    block = f"{START}\n{build_toc()}\n{END}"
    if START in text and END in text:
        before, rest = text.split(START, 1)
        after = rest.split(END, 1)[1]
        text = before + block + after
    elif START in text or END in text:
        raise SystemExit("README.md에 START/END 표시가 하나만 있습니다. 둘 다 넣어주세요.")
    else:
        text = text.rstrip() + "\n\n" + block + "\n"
    README.write_text(text, encoding="utf-8")
    print("README.md 목차를 갱신했습니다.")


if __name__ == "__main__":
    main()