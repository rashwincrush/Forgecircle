import type { Metadata } from "next";
import type { ReactNode } from "react";
import { Geist, Geist_Mono } from "next/font/google";
import "./globals.css";
import GoogleAnalytics from '@/components/GoogleAnalytics'

const geistSans = Geist({
  variable: "--font-geist-sans",
  subsets: ["latin"],
});

const geistMono = Geist_Mono({
  variable: "--font-geist-mono",
  subsets: ["latin"],
});

export const metadata: Metadata = {
  title: "Forgecircle - Alumni Engagement Platform for Indian Universities",
  description: "Unify your alumni. Strengthen your institution. Forgecircle is the alumni engagement platform trusted by Indian universities. Proven with a launch partner. Ready for yours.",
  keywords: "alumni engagement platform India, alumni management system, university alumni platform, alumni software, alumni jobs platform, mentorship network, alumni events management, alumni directory software",
  openGraph: {
    title: "Forgecircle - Alumni Engagement Platform for Indian Universities",
    description: "Unify your alumni. Strengthen your institution. Forgecircle is the alumni engagement platform trusted by Indian universities.",
    url: "https://forgecircle.in",
    siteName: "Forgecircle",
    images: [
      {
        url: "https://forgecircle.in/og-image.png",
        width: 1200,
        height: 630,
      },
    ],
    locale: "en_IN",
    type: "website",
  },
  twitter: {
    card: "summary_large_image",
    title: "Forgecircle - Alumni Engagement Platform for Indian Universities",
    description: "Unify your alumni. Strengthen your institution. Forgecircle is the alumni engagement platform trusted by Indian universities.",
    images: ["https://forgecircle.in/og-image.png"],
  },
  robots: {
    index: true,
    follow: true,
    googleBot: {
      index: true,
      follow: true,
      'max-video-preview': -1,
      'max-image-preview': 'large',
      'max-snippet': -1,
    },
  },
  verification: {
    google: "your-google-verification-code",
  },
};

export default function RootLayout({
  children,
}: Readonly<{
  children: ReactNode;
}>) {
  const schema = {
    "@context": "https://schema.org",
    "@type": "Organization",
    "name": "Forgecircle",
    "url": "https://forgecircle.in",
    "logo": "https://forgecircle.in/logo.png",
    "description": "Alumni engagement platform for Indian universities",
    "sameAs": [
      "https://linkedin.com/company/forgecircle",
      "https://twitter.com/forgecircle",
      "https://facebook.com/forgecircle"
    ],
    "contactPoint": {
      "@type": "ContactPoint",
      "contactType": "Customer Service",
      "email": "connect@forgecircle.in",
      "telephone": "+91-63691-26439",
      "areaServed": "IN",
      "availableLanguage": ["English", "Hindi"]
    },
    "address": {
      "@type": "PostalAddress",
      "addressCountry": "IN"
    }
  };

  return (
    <html
      lang="en"
      className={`${geistSans.variable} ${geistMono.variable} h-full antialiased`}
    >
      <head>
        <script
          type="application/ld+json"
          dangerouslySetInnerHTML={{ __html: JSON.stringify(schema) }}
        />
      </head>
      <body className="min-h-full flex flex-col">
        <GoogleAnalytics />
        {children}
      </body>
    </html>
  );
}
