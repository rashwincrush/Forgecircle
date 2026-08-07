import { ConfirmationDialog } from "./ConfirmationDialog";
import { useState } from "react";

const ConfirmationDialogStories = {
  title: "Shared/ConfirmationDialog",
  component: ConfirmationDialog,
  tags: ["autodocs"],
  argTypes: {
    variant: {
      control: "select",
      options: ["danger", "warning", "info"],
    },
  },
};

export default ConfirmationDialogStories;

const Template = (args) => {
  const [isOpen, setIsOpen] = useState(true);
  return (
    <ConfirmationDialog
      {...args}
      isOpen={isOpen}
      onClose={() => setIsOpen(false)}
      onConfirm={() => setIsOpen(false)}
    />
  );
};

export const Danger = Template.bind({});
Danger.args = {
  title: "Delete Group",
  description: "Are you sure you want to delete this group? This action cannot be undone.",
  confirmText: "Delete",
  variant: "danger",
  itemName: "Alumni Network 2025",
};

export const Warning = Template.bind({});
Warning.args = {
  title: "Archive Event",
  description: "This event will be archived and no longer visible to members.",
  confirmText: "Archive",
  variant: "warning",
  itemName: "Annual Alumni Meetup 2026",
};

export const Info = Template.bind({});
Info.args = {
  title: "Approve Mentor",
  description: "Approve this mentor application? The user will be notified.",
  confirmText: "Approve",
  variant: "info",
  itemName: "Dr. Rajesh Kumar — Career Mentor",
};

export const Loading = Template.bind({});
Loading.args = {
  title: "Deleting...",
  description: "Please wait while we delete this item.",
  confirmText: "Deleting...",
  variant: "danger",
  loading: true,
  itemName: "Alumni Network 2025",
};
