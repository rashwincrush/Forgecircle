import FeatureUnavailable from "./FeatureUnavailable";

const FeatureUnavailableStories = {
  title: "Shared/FeatureUnavailable",
  component: FeatureUnavailable,
  tags: ["autodocs"],
};

export default FeatureUnavailableStories;

export const Default = {
  args: {
    title: "Feature Unavailable",
    message: "This feature is currently disabled.",
  },
};

export const WithUpgrade = {
  args: {
    title: "Upgrade Required",
    message: "Mentorship is available on the Complete Campus plan.",
    showUpgrade: true,
  },
};

export const CustomMessage = {
  args: {
    title: "Jobs Module Disabled",
    message: "Your institution administrator has not enabled the jobs module. Please contact your Institute Admin to enable it.",
  },
};
