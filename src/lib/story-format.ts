const inlinePattern = /\[([^\]]+)\]\((https?:\/\/[^\s)]+)\)|\*\*([^*]+)\*\*|\*([^*]+)\*/g;

export function createStoryBody(document: Document, body: string): DocumentFragment {
  const fragment = document.createDocumentFragment();
  const paragraphs = body.split(/\n{2,}/).filter((paragraph) => paragraph.trim());

  for (const paragraphText of paragraphs) {
    const paragraph = document.createElement("p");
    const lines = paragraphText.split("\n");
    lines.forEach((line, index) => {
      if (index > 0) paragraph.append(document.createElement("br"));
      appendInlineContent(document, paragraph, line);
    });
    fragment.append(paragraph);
  }

  return fragment;
}

function appendInlineContent(document: Document, parent: HTMLElement, text: string): void {
  let position = 0;
  for (const match of text.matchAll(inlinePattern)) {
    const index = match.index ?? 0;
    if (index > position) parent.append(document.createTextNode(text.slice(position, index)));

    if (match[1] && match[2]) {
      const link = document.createElement("a");
      link.href = match[2];
      link.target = "_blank";
      link.rel = "noopener noreferrer";
      link.textContent = match[1];
      parent.append(link);
    } else if (match[3]) {
      const strong = document.createElement("strong");
      strong.textContent = match[3];
      parent.append(strong);
    } else if (match[4]) {
      const emphasis = document.createElement("em");
      emphasis.textContent = match[4];
      parent.append(emphasis);
    }

    position = index + match[0].length;
  }

  if (position < text.length) parent.append(document.createTextNode(text.slice(position)));
}
