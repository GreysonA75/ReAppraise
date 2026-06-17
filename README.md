# ReAppraise

ReAppraise is a SwiftUI iOS app that helps estimate resale or donation pricing from an item photo. It uses image hints from a Firebase Cloud Function, builds a cleaner search query, fetches comparable eBay-style listings, and applies condition-based pricing multipliers.

## Features

- Camera and photo library item capture
- Google Vision hint extraction through Firebase Functions
- Query cleanup from OCR, logos, labels, and user input
- Comparable listing based price estimates
- Condition-adjusted resale pricing
- SwiftUI interface with Firebase Swift Package dependencies

## Project Structure

- `ReAppraise/ContentView.swift` - main SwiftUI workflow
- `ReAppraise/VisionCloudService.swift` - Firebase callable wrapper for image analysis
- `ReAppraise/SearchQueryBuilder.swift` - builds user/category search queries
- `ReAppraise/SearchQueryCleaner.swift` - cleans OCR and Vision hints for search
- `ReAppraise/PriceEstimator.swift` - estimate calculation and fallback mock data
- `ReAppraise/Models.swift` - app data models and pricing multipliers

## Backend Notes

The live app expects two Firebase callable functions:

- `getVisionHints`
- `getEbayComps`

The iOS app builds without the backend source, but live estimates require those deployed functions and valid service configuration.
Before running live Firebase calls, replace the placeholder values in `ReAppraise/GoogleService-Info.plist` with your own Firebase iOS app configuration.

## Build

Open `ReAppraise.xcodeproj` in Xcode and run the `ReAppraise` scheme.
