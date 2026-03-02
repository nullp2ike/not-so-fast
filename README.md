# NotSoFast

An iOS app for recording and monitoring speed during trips, designed primarily for tracking public transit (bus) journeys.

## Features

### Trip Recording
- **GPS Speed Tracking**: Real-time speed monitoring using GPS with high accuracy navigation mode
- **Live Speed Display**: Large, color-coded speedometer showing current speed in km/h
- **Live Speed Chart**: Real-time graph showing speed history during recording
- **Background Location Updates**: Continue tracking even when the app is in the background

### Video Recording
- **In-Trip Video Capture**: Record video clips during any trip
- **Camera Preview**: Live camera preview while recording
- **Multiple Clips Per Trip**: Record as many video clips as needed during a single trip
- **Geotagged Videos**: Video clips include start and end GPS coordinates

### Trip Details
- **Route Map**: Interactive map showing your route with speed-colored segments
- **Speed Graph**: Visual chart of speed over time with threshold indicators
- **Statistics**: Max speed, average speed, time spent over 50 km/h, total readings
- **Video Playback**: Play back recorded video clips with thumbnails
- **Notes**: Add bus line number, license plate, and additional notes

### Speed Thresholds
The app uses color-coded speed indicators:
- **Blue**: Under 30 km/h
- **Green**: 30-40 km/h
- **Yellow**: 40-50 km/h
- **Red**: 50-70 km/h
- **Purple**: Over 70 km/h

### Data Management
- **SwiftData Persistence**: All trips and speed readings are stored locally
- **Trip List**: Browse all recorded trips sorted by date
- **Delete Trips**: Swipe to delete unwanted trips
- **Delete Video Clips**: Remove individual video clips via context menu

## Requirements

- iOS 17.0+
- iPhone with GPS capability
- Camera access (for video recording)
- Location Services enabled

## Permissions

The app requires the following permissions:
- **Location (When In Use)**: For GPS speed tracking
- **Camera**: For video recording
- **Microphone**: For audio in video recordings

## Technical Details

- Built with SwiftUI and SwiftData
- Uses CoreLocation for GPS tracking with automotive navigation accuracy
- Uses AVFoundation for video capture
- Charts framework for speed visualization
- MapKit for route display

## Privacy

All data is stored locally on your device. No data is transmitted to external servers.
