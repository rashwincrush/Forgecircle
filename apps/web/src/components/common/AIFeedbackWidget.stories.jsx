import { AIFeedbackWidget } from "./AIFeedbackWidget";

export default {
  title: "Common/AIFeedbackWidget",
  component: AIFeedbackWidget,
  tags: ["autodocs"],
};

export const Default = {
  args: {
    featureName: "job-post-assistant",
  },
};

export const MentorMatch = {
  args: {
    featureName: "mentor-match",
    outputId: "match-001",
  },
};

export const ProfileGenie = {
  args: {
    featureName: "profile-genie",
  },
};
