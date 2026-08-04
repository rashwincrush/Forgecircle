import { cn } from "../../lib/utils"

function Skeleton({
  className,
  ...props
}) {
  return (<div className={cn("animate-pulse rounded-lg bg-[var(--fc-border-soft)]", className)} {...props} />);
}

export { Skeleton }
