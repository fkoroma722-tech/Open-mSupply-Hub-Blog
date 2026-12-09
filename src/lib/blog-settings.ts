import type { SupabaseClient } from "@supabase/supabase-js";
import { sitePath } from "./site";

export interface SocialLink {
  label: string;
  url: string;
}

export interface ImpactMetric {
  label: string;
  value: string;
  unit: string;
  period: string;
  source: string;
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
  contact_phone: string;
  office_address: string;
  newsletter_url: string;
  dps_url: string;
  nmsa_url: string;
  about_url: string;
  strategy_button_label: string;
  strategy_title: string;
  strategy_body: string;
  impact_metrics: ImpactMetric[];
  reader_languages: string[];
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
  contact_email: "elmishubopenmsupply@gmail.com",
  contact_phone: "+23276580455",
  office_address: "Central Medical Stores, Off Jomo Kenyatta Road, New England Ville, Freetown.",
  newsletter_url: "",
  dps_url: "",
  nmsa_url: "",
  about_url: "#about",
  strategy_button_label: "Strategy 2030",
  strategy_title: "Strategy 2030",
  strategy_body: "",
  impact_metrics: [],
  reader_languages: ["en", "kri", "fr", "zh-CN", "es"],
  social_links: [],
  theme: "forest",
};

const settingsColumns = [
  "id", "site_name", "site_description", "homepage_eyebrow", "homepage_heading",
  "homepage_intro", "hero_stat_title", "hero_stat_text", "footer_tagline",
  "categories", "default_category", "default_district", "default_layout",
  "default_action", "contact_email", "contact_phone", "office_address",
  "newsletter_url", "dps_url", "nmsa_url", "about_url", "strategy_title",
  "strategy_button_label", "strategy_body", "impact_metrics", "reader_languages", "social_links",
  "theme", "updated_at",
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
    contact_email: !data.contact_email || data.contact_email === "hello@example.com"
      ? defaultBlogSettings.contact_email
      : data.contact_email,
    contact_phone: data.contact_phone || defaultBlogSettings.contact_phone,
    office_address: data.office_address || defaultBlogSettings.office_address,
    categories: Array.isArray(data.categories) && data.categories.length
      ? data.categories
      : defaultBlogSettings.categories,
    social_links: Array.isArray(data.social_links)
      ? data.social_links.filter(isSocialLink)
      : [],
    impact_metrics: Array.isArray(data.impact_metrics)
      ? data.impact_metrics.filter(isImpactMetric)
      : [],
    reader_languages: Array.isArray(data.reader_languages)
      ? data.reader_languages.filter((language): language is string => typeof language === "string")
      : defaultBlogSettings.reader_languages,
  } as BlogSettings;
}

function isSocialLink(value: unknown): value is SocialLink {
  if (!value || typeof value !== "object") return false;
  const link = value as Record<string, unknown>;
  return typeof link.label === "string" && typeof link.url === "string";
}

function isImpactMetric(value: unknown): value is ImpactMetric {
  if (!value || typeof value !== "object") return false;
  const metric = value as Record<string, unknown>;
  return ["label", "value", "unit", "period", "source"]
    .every((key) => typeof metric[key] === "string");
}

function safeWebUrl(value: string): string | null {
  try {
    const url = new URL(value);
    return url.protocol === "https:" || url.protocol === "http:" ? url.href : null;
  } catch {
    return null;
  }
}

function safeMenuUrl(value: string): string | null {
  const trimmed = value.trim();
  if (/^#[A-Za-z][\w-]*$/.test(trimmed)) return trimmed;
  if (trimmed.startsWith("/") && !trimmed.startsWith("//")) return trimmed;
  return safeWebUrl(trimmed);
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
  const phoneLink = document.querySelector<HTMLAnchorElement>("#contact-phone");
  const phoneRow = document.querySelector<HTMLElement>("#contact-phone-row");
  if (phoneLink) {
    phoneLink.href = `tel:${settings.contact_phone.replace(/[^\d+]/g, "")}`;
    phoneLink.textContent = settings.contact_phone;
  }
  if (phoneRow) phoneRow.hidden = !settings.contact_phone;
  const address = document.querySelector<HTMLElement>("#office-address");
  if (address) address.textContent = settings.office_address;
  const addressRow = document.querySelector<HTMLElement>("#office-address-row");
  if (addressRow) addressRow.hidden = !settings.office_address;
  const footerEmail = document.querySelector<HTMLAnchorElement>("#footer-email");
  if (footerEmail) {
    footerEmail.href = `mailto:${settings.contact_email}`;
    footerEmail.textContent = settings.contact_email;
  }

  const menuLinks = document.querySelector<HTMLElement>("#main-menu-links");
  if (menuLinks) {
    menuLinks.replaceChildren();
    const items = [
      { label: "Explore by district", url: "#district-explorer" },
      { label: "Impact snapshots", url: "#impact-section" },
      { label: "Resource library", url: "#resource-section" },
      { label: "Strategy 2030", url: "#strategy-section" },
      { label: "Share feedback", url: "#reader-feedback" },
      { label: "DPS", url: sitePath("dps/") },
      ...(settings.dps_url ? [{ label: "DPS website", url: settings.dps_url }] : []),
      { label: "NMSA", url: sitePath("nmsa/") },
      ...(settings.nmsa_url ? [{ label: "NMSA website", url: settings.nmsa_url }] : []),
      { label: "About us", url: settings.about_url },
    ];
    for (const item of items) {
      const url = safeMenuUrl(item.url);
      if (!url) {
        const label = document.createElement("span");
        label.textContent = item.label;
        label.title = "An administrator can set this destination in blog settings.";
        label.setAttribute("aria-disabled", "true");
        menuLinks.append(label);
        continue;
      }
      const anchor = document.createElement("a");
      anchor.href = url.startsWith("#") && !document.querySelector(url)
        ? new URL(sitePath(url), window.location.origin).toString()
        : url;
      anchor.textContent = item.label;
      if (/^https?:/i.test(url)) {
        anchor.target = "_blank";
        anchor.rel = "noopener noreferrer";
      }
      menuLinks.append(anchor);
    }
  }

  const strategyButton = document.querySelector<HTMLButtonElement>("#strategy-toggle");
  const strategyHeading = document.querySelector<HTMLElement>("#strategy-title");
  const strategyContent = document.querySelector<HTMLElement>("#strategy-content");
  if (strategyButton) {
    strategyButton.textContent = settings.strategy_button_label;
    strategyButton.hidden = !settings.strategy_body.trim();
  }
  if (strategyHeading) strategyHeading.textContent = settings.strategy_title;
  if (strategyContent) strategyContent.textContent = settings.strategy_body;

  const metricContainer = document.querySelector<HTMLElement>("#impact-metrics");
  const metricsSection = document.querySelector<HTMLElement>("#impact-section");
  if (metricContainer && metricsSection) {
    metricContainer.replaceChildren();
    metricsSection.hidden = !settings.impact_metrics.length;
    for (const metric of settings.impact_metrics) {
      const item = document.createElement("article");
      item.className = "impact-card";
      const value = document.createElement("strong");
      value.textContent = `${metric.value}${metric.unit ? ` ${metric.unit}` : ""}`;
      const label = document.createElement("h3");
      label.textContent = metric.label;
      const details = document.createElement("p");
      details.textContent = `${metric.period} · Source: ${metric.source}`;
      item.append(value, label, details);
      metricContainer.append(item);
    }
  }

  const languageSelect = document.querySelector<HTMLSelectElement>("#reader-language");
  if (languageSelect) {
    const names: Record<string, string> = {
      en: "English (original)", kri: "Krio", fr: "French",
      "zh-CN": "Mandarin Chinese", es: "Spanish", pt: "Portuguese",
      ar: "Arabic", de: "German",
    };
    languageSelect.replaceChildren();
    for (const language of [...new Set(settings.reader_languages)]) {
      const option = document.createElement("option");
      option.value = language;
      option.textContent = names[language] ?? language;
      languageSelect.append(option);
    }
    if (![...languageSelect.options].some((option) => option.value === "en")) {
      const english = document.createElement("option");
      english.value = "en";
      english.textContent = names.en;
      languageSelect.prepend(english);
    }
    languageSelect.value = "en";
  }

  const subscribeForm = document.querySelector<HTMLFormElement>("#subscribe-form");
  if (settings.newsletter_url) {
    const newsletterUrl = safeWebUrl(settings.newsletter_url);
    if (newsletterUrl) {
      if (subscribeForm) subscribeForm.action = newsletterUrl;
    }
  } else {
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
