type ChartSpec = {
  type: "bar" | "line" | "pie";
  title: string;
  labels: string[];
  values: number[];
};

const chartTokenPattern = /\[\[chart:([^\]]+)\]\]/g;
const inlinePattern = /\[([^\]]+)\]\((https?:\/\/[^\s)]+)\)|\*\*([^*]+)\*\*|\*([^*]+)\*/g;
const chartColors = ["#207a55", "#5d7327", "#385e7a", "#ba7e24", "#9d5a78", "#62736b"];

export function createStoryBody(document: Document, body: string): DocumentFragment {
  const fragment = document.createDocumentFragment();
  let position = 0;

  for (const match of body.matchAll(chartTokenPattern)) {
    const index = match.index ?? 0;
    appendParagraphs(document, fragment, body.slice(position, index));
    const chart = parseChart(match[1]);
    if (chart) fragment.append(createChart(document, chart));
    else appendParagraphs(document, fragment, match[0]);
    position = index + match[0].length;
  }

  appendParagraphs(document, fragment, body.slice(position));
  return fragment;
}

export function createStoryExcerpt(body: string, maximumLength = 180): string {
  const excerpt = body
    .replace(chartTokenPattern, " [Chart] ")
    .replace(/\[([^\]]+)\]\(https?:\/\/[^\s)]+\)/g, "$1")
    .replace(/\*\*([^*]+)\*\*|\*([^*]+)\*/g, "$1$2")
    .replace(/\s+/g, " ")
    .trim();
  return excerpt.length > maximumLength
    ? `${excerpt.slice(0, maximumLength - 1).trimEnd()}…`
    : excerpt;
}

function appendParagraphs(document: Document, fragment: DocumentFragment, text: string): void {
  const paragraphs = text.split(/\n{2,}/).filter((paragraph) => paragraph.trim());
  for (const paragraphText of paragraphs) {
    const paragraph = document.createElement("p");
    const lines = paragraphText.split("\n");
    lines.forEach((line, index) => {
      if (index > 0) paragraph.append(document.createElement("br"));
      appendInlineContent(document, paragraph, line);
    });
    fragment.append(paragraph);
  }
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

function parseChart(encoded: string): ChartSpec | null {
  try {
    const value: unknown = JSON.parse(decodeURIComponent(encoded));
    if (!value || typeof value !== "object") return null;
    const chart = value as Partial<ChartSpec>;
    if (
      !["bar", "line", "pie"].includes(chart.type ?? "") ||
      typeof chart.title !== "string" ||
      !Array.isArray(chart.labels) ||
      !Array.isArray(chart.values) ||
      chart.labels.length < 2 ||
      chart.labels.length > 12 ||
      chart.labels.length !== chart.values.length ||
      chart.labels.some((label) => typeof label !== "string" || label.length > 80) ||
      chart.values.some((item) => typeof item !== "number" || !Number.isFinite(item) || item < 0)
    ) return null;

    return {
      type: chart.type as ChartSpec["type"],
      title: chart.title.slice(0, 120),
      labels: chart.labels,
      values: chart.values,
    };
  } catch {
    return null;
  }
}

function createChart(document: Document, chart: ChartSpec): HTMLElement {
  const figure = document.createElement("figure");
  figure.className = `story-chart story-chart-${chart.type}`;
  const caption = document.createElement("figcaption");
  caption.textContent = chart.title;
  figure.append(caption);

  if (chart.type === "bar") {
    const maximum = Math.max(...chart.values, Number.EPSILON);
    const bars = document.createElement("div");
    bars.className = "chart-bars";
    bars.setAttribute("role", "list");
    chart.labels.forEach((label, index) => {
      const row = document.createElement("div");
      row.className = "chart-bar-row";
      row.setAttribute("role", "listitem");
      const name = document.createElement("span");
      name.className = "chart-label";
      name.textContent = label;
      const track = document.createElement("span");
      track.className = "chart-bar-track";
      const bar = document.createElement("span");
      bar.className = "chart-bar";
      bar.style.width = `${(chart.values[index] / maximum) * 100}%`;
      track.append(bar);
      const value = document.createElement("span");
      value.className = "chart-value";
      value.textContent = String(chart.values[index]);
      row.append(name, track, value);
      bars.append(row);
    });
    figure.append(bars);
  } else if (chart.type === "line") {
    const maximum = Math.max(...chart.values, Number.EPSILON);
    const points = chart.values.map((value, index) => {
      const x = chart.values.length === 1 ? 300 : 24 + index * (552 / (chart.values.length - 1));
      const y = 188 - (value / maximum) * 160;
      return `${x},${y}`;
    }).join(" ");
    const svg = document.createElementNS("http://www.w3.org/2000/svg", "svg");
    svg.setAttribute("viewBox", "0 0 600 210");
    svg.setAttribute("role", "img");
    svg.setAttribute("aria-label", `${chart.title}: ${chart.labels.map((label, index) => `${label} ${chart.values[index]}`).join(", ")}`);
    const line = document.createElementNS("http://www.w3.org/2000/svg", "polyline");
    line.setAttribute("points", points);
    line.setAttribute("class", "chart-line");
    svg.append(line);
    chart.values.forEach((value, index) => {
      const x = chart.values.length === 1 ? 300 : 24 + index * (552 / (chart.values.length - 1));
      const y = 188 - (value / maximum) * 160;
      const dot = document.createElementNS("http://www.w3.org/2000/svg", "circle");
      dot.setAttribute("cx", String(x));
      dot.setAttribute("cy", String(y));
      dot.setAttribute("r", "5");
      dot.setAttribute("class", "chart-point");
      svg.append(dot);
    });
    figure.append(svg, createChartLegend(document, chart));
  } else {
    const total = chart.values.reduce((sum, value) => sum + value, 0);
    if (total === 0) {
      const empty = document.createElement("p");
      empty.textContent = "Add at least one value greater than zero to display this chart.";
      figure.append(empty);
    } else {
      let end = 0;
      const segments = chart.values.map((value, index) => {
        const start = end;
        end += (value / total) * 100;
        return `${chartColors[index % chartColors.length]} ${start}% ${end}%`;
      });
      const pie = document.createElement("div");
      pie.className = "chart-pie";
      pie.style.backgroundImage = `conic-gradient(${segments.join(",")})`;
      pie.setAttribute("role", "img");
      pie.setAttribute("aria-label", `${chart.title}: ${chart.labels.map((label, index) => `${label} ${chart.values[index]}`).join(", ")}`);
      figure.append(pie, createChartLegend(document, chart));
    }
  }

  return figure;
}

function createChartLegend(document: Document, chart: ChartSpec): HTMLElement {
  const legend = document.createElement("ul");
  legend.className = "chart-legend";
  chart.labels.forEach((label, index) => {
    const item = document.createElement("li");
    const swatch = document.createElement("span");
    swatch.className = "chart-swatch";
    swatch.style.backgroundColor = chartColors[index % chartColors.length];
    const text = document.createElement("span");
    text.textContent = `${label}: ${chart.values[index]}`;
    item.append(swatch, text);
    legend.append(item);
  });
  return legend;
}
