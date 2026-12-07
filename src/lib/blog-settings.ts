import type { SupabaseClient } from "@supabase/supabase-js";

export interface SocialLink {
  label: string;
  url: string;
}

export interface BlogSettings {
  id: number;
  site_name: string;
  site_description: string;
  homepage_eyebrow: string;
  homepage_heading: string;
  homepage_intro: string;
  hero_stat_title: string;
  hero_stat_text: string;
  footer_tagline: string;
  categories: string[];
  default_category: string;
  default_district: string;
  default_layout: "photo-top" | "photo-left" | "photo-right" | "text-only";
  default_action: "draft" | "publish";
  contact_email: string;
  newsletter_url: string;
  social_links: SocialLink[];
  theme: "forest" | "ocean" | "plum" | "sunset";
  updated_at?: string;
}

export const defaultBlogSettings: BlogSettings = {
  id: 1,
  site_name: "Open mSupply Hub",
  site_description: "Stories, insights, and field work from the Open mSupply Hub community.",
  homepage_eyebrow: "Open mSupply Journal",
  homepage_heading: "Better systems. Stronger supply chains.",
  homepage_intro: "Ideas and field stories from the people building more reliable, accessible health supply chains.",
  hero_stat_title: "One hub.",
  hero_stat_text: "Shared lessons for supply chain teams, partners, and communities.",
  footer_tagline: "Supply chain insight for stronger health systems",
  categories: ["news", "review", "rollout", "training", "mentoring", "baseline", "support"],
  default_category: "news",
  default_district: "National",
  default_layout: "photo-top",
  default_action: "draft",
  contact_email: "hello@example.com",
  newsletter_url: "",
  social_links: [],
  theme: "forest",
};

const settingsColumns = [
  "id", "site_name", "site_description", "homepage_eyebrow", "homepage_heading",
  "homepage_intro", "hero_stat_title", "hero_stat_text", "footer_tagline",
  "categories", "default_category", "default_district", "default_layout",
  "default_action", "contact_email", "newsletter_url", "social_links", "theme",
  "updated_at",
].join(",");

export async function fetchBlogSettings(client: SupabaseClient): Promise<BlogSettings> {
  const { data, error } = await client
    .from("blog_settings")
    .select(settingsColumns)
    .eq("id", 1)
    .maybeSingle();

  if (error) throw error;
  if (!data) return { ...defaultBlogSettings };

  return {
    ...defaultBlogSettings,
    ...data,
    categories: Array.isArray(data.categories) && data.categories.length
      ? data.categories
      : defaultBlogSettings.categories,
    social_links: Array.isArray(data.social_links)
      ? data.social_links.filter(isSocialLink)
      : [],
  } as BlogSettings;
}

function isSocialLink(value: unknown): value is SocialLink {
  if (!value || typeof value !== "object") return false;
  const link = value as Record<string, unknown>;
  return typeof link.label === "string" && typeof link.url === "string";
}

function safeWebUrl(value: string): string | null {
  try {
    const url = new URL(value);
    return url.protocol === "https:" || url.protocol === "http:" ? url.href : null;
  } catch {
    return null;
  }
}

export function applyBlogSettings(settings: BlogSettings): void {
  document.querySelectorAll<HTMLElement>("[data-site-name]").forEach((element) => {
    element.textContent = settings.site_name;
  });
  document.querySelectorAll<HTMLElement>("[data-setting-text]").forEach((element) => {
    const key = element.dataset.settingText as keyof BlogSettings;
    const value = settings[key];
    if (typeof value === "string") element.textContent = value;
  });

  const title = document.querySelector("title");
  if (title) title.textContent = `${title.dataset.pageTitle ?? "Insights"} | ${settings.site_name}`;
  document.body.dataset.currentSiteName = settings.site_name;
  const description = document.querySelector<HTMLMetaElement>('meta[name="description"]');
  if (description) description.content = settings.site_description;
  document.body.dataset.theme = settings.theme;

  const contactLink = document.querySelector<HTMLAnchorElement>("#contact-link");
  if (contactLink) contactLink.href = `mailto:${settings.contact_email}`;

  const newsletterLink = document.querySelector<HTMLAnchorElement>("#newsletter-link");
  const subscribeForm = document.querySelector<HTMLFormElement>("#subscribe-form");
  if (settings.newsletter_url) {
    const newsletterUrl = safeWebUrl(settings.newsletter_url);
    if (newsletterUrl) {
      if (newsletterLink) newsletterLink.href = newsletterUrl;
      if (subscribeForm) subscribeForm.action = newsletterUrl;
    }
  } else {
    if (newsletterLink) newsletterLink.href = "#newsletter";
    if (subscribeForm) subscribeForm.action = `mailto:${settings.contact_email}`;
  }

  const socialLinks = document.querySelector<HTMLElement>("#social-links");
  if (socialLinks) {
    socialLinks.replaceChildren();
    for (const socialLink of settings.social_links) {
      const url = safeWebUrl(socialLink.url);
      if (!url || !socialLink.label.trim()) continue;
      const anchor = document.createElement("a");
      anchor.href = url;
      anchor.textContent = socialLink.label.trim();
      anchor.rel = "noopener noreferrer";
      anchor.target = "_blank";
      socialLinks.append(anchor);
    }
  }
}
