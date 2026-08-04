import * as React from "react"

import { cn } from "../../lib/utils"

const Input = React.forwardRef(({ className, type, ...props }, ref) => (
  <input
    type={type}
    ref={ref}
    className={cn(
      "flex h-10 w-full rounded-lg border border-[var(--fc-border-strong)] bg-[var(--fc-surface)] px-3 py-2 text-sm text-[var(--fc-text-body)] ring-offset-[var(--fc-surface)] file:border-0 file:bg-transparent file:text-sm file:font-medium placeholder:text-[var(--fc-text-muted)] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-primary)] focus-visible:ring-offset-2 disabled:cursor-not-allowed disabled:opacity-50 min-h-[44px]",
      className
    )}
    {...props}
  />
))
Input.displayName = "Input"

export { Input }
