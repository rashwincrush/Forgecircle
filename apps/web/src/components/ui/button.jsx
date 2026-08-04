import * as React from "react"
import { Slot } from "@radix-ui/react-slot"
import { cva } from "class-variance-authority";

import { cn } from "../../lib/utils"

const buttonVariants = cva(
  "inline-flex items-center justify-center gap-2 whitespace-nowrap rounded-lg text-sm font-medium transition-all duration-200 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-primary)] focus-visible:ring-offset-2 focus-visible:ring-offset-white/80 disabled:pointer-events-none disabled:opacity-50 disabled:cursor-not-allowed [&_svg]:pointer-events-none [&_svg]:size-4 [&_svg]:shrink-0",
  {
    variants: {
      variant: {
        default: "bg-[var(--fc-primary)] text-[var(--fc-text-on-primary)] hover:bg-[var(--fc-primary-hover)] hover:shadow-md active:scale-95",
        destructive:
          "bg-destructive text-white hover:bg-destructive/90 hover:shadow-md active:scale-95",
        outline:
          "border-2 border-[var(--fc-primary)] bg-transparent text-[var(--fc-primary-text)] hover:bg-[var(--fc-primary)] hover:text-[var(--fc-text-on-primary)] hover:shadow-md active:scale-95",
        secondary:
          "bg-[var(--fc-primary-soft)] text-[var(--fc-primary-text)] hover:bg-[var(--fc-primary-soft)] hover:shadow-sm active:scale-95",
        ghost: "hover:bg-[var(--fc-primary-soft)] hover:text-[var(--fc-primary-text)] active:scale-95",
        link: "text-[var(--fc-primary-text)] underline underline-offset-2 hover:no-underline hover:text-[var(--fc-primary)] focus-visible:ring-2 focus-visible:ring-[var(--fc-primary)]",
      },
      size: {
        default: "h-10 px-4 py-2 min-h-[44px]",
        sm: "h-9 rounded-lg px-3 min-h-[36px]",
        lg: "h-11 rounded-lg px-8 min-h-[44px]",
        icon: "h-10 w-10 min-h-[44px] min-w-[44px] p-0",
      },
    },
    defaultVariants: {
      variant: "default",
      size: "default",
    },
  }
)

const Button = React.forwardRef(({ className, variant, size, asChild = false, ...props }, ref) => {
  const Comp = asChild ? Slot : "button"
  return (
    <Comp
      className={cn(buttonVariants({ variant, size, className }))}
      ref={ref}
      {...props} />
  );
})
Button.displayName = "Button"

export { Button, buttonVariants }
