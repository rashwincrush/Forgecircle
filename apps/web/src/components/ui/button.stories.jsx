import { Button } from "./button";
import { PlusIcon } from "@heroicons/react/24/outline";

const ButtonStories = {
  title: "UI/Button",
  component: Button,
  tags: ["autodocs"],
  argTypes: {
    variant: {
      control: "select",
      options: ["default", "destructive", "outline", "secondary", "ghost", "link"],
    },
    size: {
      control: "select",
      options: ["default", "sm", "lg", "icon"],
    },
    disabled: { control: "boolean" },
  },
};

export default ButtonStories;

export const Default = {
  args: {
    children: "Button",
  },
};

export const Destructive = {
  args: {
    variant: "destructive",
    children: "Delete",
  },
};

export const Outline = {
  args: {
    variant: "outline",
    children: "Cancel",
  },
};

export const Secondary = {
  args: {
    variant: "secondary",
    children: "Secondary",
  },
};

export const Ghost = {
  args: {
    variant: "ghost",
    children: "Ghost",
  },
};

export const Link = {
  args: {
    variant: "link",
    children: "Link Button",
  },
};

export const Small = {
  args: {
    size: "sm",
    children: "Small",
  },
};

export const Large = {
  args: {
    size: "lg",
    children: "Large",
  },
};

export const WithIcon = {
  args: {
    children: (
      <>
        <PlusIcon className="w-4 h-4" />
        Create New
      </>
    ),
  },
};

export const IconOnly = {
  args: {
    size: "icon",
    "aria-label": "Add",
    children: <PlusIcon className="w-4 h-4" />,
  },
};

export const Disabled = {
  args: {
    disabled: true,
    children: "Disabled",
  },
};
