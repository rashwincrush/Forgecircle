import * as React from "react"
import { cva } from "class-variance-authority"

import { cn } from "../../lib/utils"

const badgeVariants = cva(
  "inline-flex items-center rounded-full border px-2.5 py-0.5 text-xs font-semibold transition-colors focus:outline-none focus:ring-2 focus:ring-[var(--fc-primary)] focus:ring-offset-2",
  {
    variants: {
      variant: {
        default: "border-transparent bg-[var(--fc-primary-soft)] text-[var(--fc-primary-text)] hover:bg-[var(--fc-primary-soft)]",
        secondary: "border-transparent bg-[var(--fc-border-soft)] text-[var(--fc-text-muted)] hover:bg-[var(--fc-border-soft)]",
        destructive: "border-transparent bg-red-100 text-red-800 hover:bg-red-100",
        outline: "text-[var(--fc-text-body)] border-[var(--fc-border-strong)]",
        success: "border-transparent bg-green-100 text-green-800 hover:bg-green-100",
        warning: "border-transparent bg-slate-100 text-slate-800 hover:bg-slate-100",
      },
    },
    defaultVariants: {
      variant: "default",
    },
  }
)

function Badge({ className, variant, ...props }) {
  return (
    <div className={cn(badgeVariants({ variant }), className)} {...props} />
  )
}

export { Badge, badgeVariants }
