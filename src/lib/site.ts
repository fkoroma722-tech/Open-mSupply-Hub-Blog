export function sitePath(path = ""): string {
  const basePath = import.meta.env.BASE_URL.replace(/\/+$/, "");
  const relativePath = path.replace(/^\/+/, "");
  return `${basePath}/${relativePath}`;
}
