import * as React from "react"
import { Slot } from "@radix-ui/react-slot"
import { cva } from "class-variance-authority"

import { cn } from "../../lib/utils"
import { Label } from "./label"

/**
 * Lightweight Form primitives — shadcn-compatible API but
 * framework-agnostic (no react-hook-form dependency).
 *
 * Usage:
 *   <FormField name="email">
 *     <FormLabel>Email</FormLabel>
 *     <FormControl><Input ... /></FormControl>
 *     <FormDescription>We'll never share your email.</FormDescription>
 *     <FormMessage>{error}</FormMessage>
 *   </FormField>
 */

const FormFieldContext = React.createContext({})
const FormItemContext = React.createContext({})

const FormField = ({ name, children, ...props }) => (
  <FormFieldContext.Provider value={{ name }}>
    <div data-field={name} {...props}>{children}</div>
  </FormFieldContext.Provider>
)

const FormItem = React.forwardRef(({ className, ...props }, ref) => {
  const id = React.useId()
  return (
    <FormItemContext.Provider value={{ id }}>
      <div ref={ref} className={cn("space-y-2", className)} {...props} />
    </FormItemContext.Provider>
  )
})
FormItem.displayName = "FormItem"

const FormLabel = React.forwardRef(({ className, ...props }, ref) => {
  const { id } = React.useContext(FormItemContext)
  return <Label ref={ref} htmlFor={id} className={cn(className)} {...props} />
})
FormLabel.displayName = "FormLabel"

const FormControl = React.forwardRef(({ ...props }, ref) => {
  const { id } = React.useContext(FormItemContext)
  return <Slot ref={ref} id={id} {...props} />
})
FormControl.displayName = "FormControl"

const FormDescription = React.forwardRef(({ className, ...props }, ref) => (
  <p ref={ref} className={cn("text-xs text-muted-foreground", className)} {...props} />
))
FormDescription.displayName = "FormDescription"

const FormMessage = React.forwardRef(({ className, children, ...props }, ref) => (
  <p
    ref={ref}
    className={cn("text-xs font-medium text-destructive", className)}
    {...props}
  >
    {children}
  </p>
))
FormMessage.displayName = "FormMessage"

export {
  FormField,
  FormItem,
  FormLabel,
  FormControl,
  FormDescription,
  FormMessage,
}
