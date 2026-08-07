import { Breadcrumbs } from "./Breadcrumbs";

const BreadcrumbsStories = {
  title: "Common/Breadcrumbs",
  component: Breadcrumbs,
  tags: ["autodocs"],
};

export default BreadcrumbsStories;

export const Default = {
  args: {
    items: [
      { label: "Home", href: "/dashboard" },
      { label: "Admin", href: "/admin" },
      { label: "Users", href: "/admin/users" },
    ],
  },
};

export const TwoLevels = {
  args: {
    items: [
      { label: "Jobs", href: "/jobs" },
      { label: "Software Engineer at Google", href: null },
    ],
  },
};

export const SingleLevel = {
  args: {
    items: [
      { label: "Dashboard" },
    ],
  },
};

export const FiveLevels = {
  args: {
    items: [
      { label: "Home", href: "/" },
      { label: "Platform", href: "/platform" },
      { label: "Institutions", href: "/platform/tenants" },
      { label: "IIT Bombay", href: "/platform/tenants/123" },
      { label: "Settings" },
    ],
  },
};
