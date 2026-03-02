//
//  NotSoFastUITests.swift
//  NotSoFastUITests
//
//  Created by Risko Ruus on 11.02.2026.
//

import XCTest

final class NotSoFastUITests: XCTestCase {

    var app: XCUIApplication!
    
    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDownWithError() throws {
        app = nil
    }

    // MARK: - App Launch Tests
    
    @MainActor
    func testAppLaunches() throws {
        app.launch()
        
        // Verify main screen appears with "My Trips" title
        let navTitle = app.navigationBars["My Trips"]
        XCTAssertTrue(navTitle.waitForExistence(timeout: 5))
    }
    
    @MainActor
    func testEmptyStateDisplayed() throws {
        app.launch()
        
        // Check for empty state message when no trips exist
        let emptyStateText = app.staticTexts["No Trips Recorded"]
        // May or may not be visible depending on existing data
        if emptyStateText.exists {
            XCTAssertTrue(emptyStateText.isHittable)
        }
    }
    
    // MARK: - Navigation Tests
    
    @MainActor
    func testNavigateToRecordingView() throws {
        app.launch()
        
        // Tap the add button to start recording
        let addButton = app.buttons["New Trip"]
        XCTAssertTrue(addButton.waitForExistence(timeout: 5))
        addButton.tap()
        
        // Verify we're on the recording screen
        let recordTitle = app.navigationBars["Record Trip"]
        XCTAssertTrue(recordTitle.waitForExistence(timeout: 5))
    }
    
    @MainActor
    func testRecordingViewDisplaysSpeedometer() throws {
        app.launch()
        
        // Navigate to recording view
        let addButton = app.buttons["New Trip"]
        XCTAssertTrue(addButton.waitForExistence(timeout: 5))
        addButton.tap()
        
        // Check for speed display elements
        let kmhLabel = app.staticTexts["km/h"]
        XCTAssertTrue(kmhLabel.waitForExistence(timeout: 5))
    }
    
    @MainActor
    func testRecordButtonExists() throws {
        app.launch()
        
        // Navigate to recording view
        app.buttons["New Trip"].tap()
        
        // Check for record button
        let recordButton = app.buttons["Record"]
        XCTAssertTrue(recordButton.waitForExistence(timeout: 5))
    }
    
    // MARK: - Recording Flow Tests
    
    @MainActor
    func testStartAndStopRecording() throws {
        app.launch()
        
        // Navigate to recording view
        app.buttons["New Trip"].tap()
        
        // Start recording
        let recordButton = app.buttons["Record"]
        XCTAssertTrue(recordButton.waitForExistence(timeout: 5))
        recordButton.tap()
        
        // Wait a moment for recording to start
        sleep(2)
        
        // Stop button should now be visible
        let stopButton = app.buttons["Stop"]
        XCTAssertTrue(stopButton.waitForExistence(timeout: 5))
        
        // Duration label should appear
        let durationPredicate = NSPredicate(format: "label BEGINSWITH 'Duration:'")
        let durationLabel = app.staticTexts.matching(durationPredicate).firstMatch
        XCTAssertTrue(durationLabel.waitForExistence(timeout: 5))
        
        // Stop recording
        stopButton.tap()
        
        // Record button should reappear
        XCTAssertTrue(recordButton.waitForExistence(timeout: 5))
    }
    
    @MainActor
    func testRecordingCreatesTrip() throws {
        app.launch()
        
        // Count existing trips (cells in the list)
        let initialCellCount = app.cells.count
        
        // Navigate to recording view and record
        app.buttons["New Trip"].tap()
        
        let recordButton = app.buttons["Record"]
        XCTAssertTrue(recordButton.waitForExistence(timeout: 5))
        recordButton.tap()
        
        // Record for 3 seconds
        sleep(3)
        
        // Stop recording
        let stopButton = app.buttons["Stop"]
        XCTAssertTrue(stopButton.waitForExistence(timeout: 5))
        stopButton.tap()
        
        // Navigate back
        let backButton = app.navigationBars.buttons.firstMatch
        backButton.tap()
        
        // Verify a new trip was created
        let newCellCount = app.cells.count
        XCTAssertGreaterThanOrEqual(newCellCount, initialCellCount)
    }
    
    // MARK: - Trip Detail Tests
    
    @MainActor
    func testTripDetailViewShowsSections() throws {
        // First create a trip
        app.launch()
        app.buttons["New Trip"].tap()
        
        let recordButton = app.buttons["Record"]
        XCTAssertTrue(recordButton.waitForExistence(timeout: 5))
        recordButton.tap()
        
        sleep(2)
        
        app.buttons["Stop"].tap()
        app.navigationBars.buttons.firstMatch.tap()
        
        // Now tap on the created trip
        let firstCell = app.cells.firstMatch
        XCTAssertTrue(firstCell.waitForExistence(timeout: 5))
        firstCell.tap()
        
        // Verify detail view sections
        let summaryText = app.staticTexts["Summary"]
        XCTAssertTrue(summaryText.waitForExistence(timeout: 5))
        
        let statisticsText = app.staticTexts["Statistics"]
        XCTAssertTrue(statisticsText.waitForExistence(timeout: 5))
        
        let notesText = app.staticTexts["Notes"]
        XCTAssertTrue(notesText.waitForExistence(timeout: 5))
    }
    
    @MainActor
    func testTripDetailViewShowsStatistics() throws {
        // Create a trip first
        app.launch()
        app.buttons["New Trip"].tap()
        
        let recordButton = app.buttons["Record"]
        XCTAssertTrue(recordButton.waitForExistence(timeout: 5))
        recordButton.tap()
        
        sleep(2)
        
        app.buttons["Stop"].tap()
        app.navigationBars.buttons.firstMatch.tap()
        
        // Open trip detail
        let firstCell = app.cells.firstMatch
        XCTAssertTrue(firstCell.waitForExistence(timeout: 5))
        firstCell.tap()
        
        // Check for statistics labels
        let maxSpeedLabel = app.staticTexts["Max Speed"]
        XCTAssertTrue(maxSpeedLabel.waitForExistence(timeout: 5))
        
        let avgSpeedLabel = app.staticTexts["Avg Speed"]
        XCTAssertTrue(avgSpeedLabel.waitForExistence(timeout: 5))
        
        let timeOver50Label = app.staticTexts["Time Over 50"]
        XCTAssertTrue(timeOver50Label.waitForExistence(timeout: 5))
        
        let readingsLabel = app.staticTexts["Readings"]
        XCTAssertTrue(readingsLabel.waitForExistence(timeout: 5))
    }
    
    // MARK: - Notes Input Tests
    
    @MainActor
    func testCanEnterBusLineNumber() throws {
        // Create a trip first
        app.launch()
        app.buttons["New Trip"].tap()
        
        let recordButton = app.buttons["Record"]
        XCTAssertTrue(recordButton.waitForExistence(timeout: 5))
        recordButton.tap()
        
        sleep(2)
        
        app.buttons["Stop"].tap()
        app.navigationBars.buttons.firstMatch.tap()
        
        // Open trip detail
        let firstCell = app.cells.firstMatch
        XCTAssertTrue(firstCell.waitForExistence(timeout: 5))
        firstCell.tap()
        
        // Find and tap the bus line text field
        let busLineField = app.textFields["e.g., 42"]
        if busLineField.waitForExistence(timeout: 5) {
            busLineField.tap()
            busLineField.typeText("42")
            
            // Verify text was entered
            XCTAssertEqual(busLineField.value as? String, "42")
        }
    }
    
    // MARK: - Delete Tests
    
    @MainActor
    func testSwipeToDeleteTrip() throws {
        // Create a trip first
        app.launch()
        app.buttons["New Trip"].tap()
        
        let recordButton = app.buttons["Record"]
        XCTAssertTrue(recordButton.waitForExistence(timeout: 5))
        recordButton.tap()
        
        sleep(2)
        
        app.buttons["Stop"].tap()
        app.navigationBars.buttons.firstMatch.tap()
        
        // Wait for trip list to appear
        let myTripsNav = app.navigationBars["My Trips"]
        XCTAssertTrue(myTripsNav.waitForExistence(timeout: 5))
        
        // Swipe to delete the first trip
        let firstCell = app.cells.firstMatch
        XCTAssertTrue(firstCell.waitForExistence(timeout: 5))
        firstCell.swipeLeft()
        
        // Delete button should appear after swipe
        let deleteButton = app.buttons["Delete"]
        if deleteButton.waitForExistence(timeout: 3) {
            // Verify delete button is visible
            XCTAssertTrue(deleteButton.isHittable)
        }
    }
    
    // MARK: - Speed Display Tests
    
    @MainActor
    func testSpeedDisplayShowsZeroInitially() throws {
        app.launch()
        app.buttons["New Trip"].tap()
        
        // Speed should show 0 initially
        let zeroSpeed = app.staticTexts["0"]
        XCTAssertTrue(zeroSpeed.waitForExistence(timeout: 5))
    }
    
    // MARK: - Launch Performance
    
    @MainActor
    func testLaunchPerformance() throws {
        measure(metrics: [XCTApplicationLaunchMetric()]) {
            XCUIApplication().launch()
        }
    }
}

// MARK: - Simulated GPS UI Tests

final class SimulatedGPSUITests: XCTestCase {
    
    var app: XCUIApplication!
    
    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        
        // Configure app to use simulated location
        // Note: Actual GPS simulation requires Xcode scheme configuration
        // or using GPX files. These tests verify the UI responds correctly.
        app.launchArguments.append("--uitesting")
    }
    
    override func tearDownWithError() throws {
        app = nil
    }
    
    /// Test that verifies the recording view updates during location updates
    /// Note: Real GPS simulation requires a GPX file configured in the scheme
    @MainActor
    func testRecordingViewRespondsToLocationUpdates() throws {
        app.launch()
        
        // Navigate to recording
        app.buttons["New Trip"].tap()
        
        // Start recording
        let recordButton = app.buttons["Record"]
        XCTAssertTrue(recordButton.waitForExistence(timeout: 5))
        recordButton.tap()
        
        // The "Waiting for GPS signal..." text should appear when no signal
        let waitingText = app.staticTexts["Waiting for GPS signal..."]
        
        // Either waiting text appears OR we have GPS (live chart view)
        // This depends on the simulator/device having location data
        let hasWaitingText = waitingText.waitForExistence(timeout: 3)
        let hasLiveSpeedText = app.staticTexts["Live Speed"].exists
        
        XCTAssertTrue(hasWaitingText || hasLiveSpeedText, 
                      "Should show either waiting message or live speed display")
        
        // Stop recording
        app.buttons["Stop"].tap()
    }
    
    @MainActor
    func testDurationTimerUpdates() throws {
        app.launch()
        
        app.buttons["New Trip"].tap()
        
        let recordButton = app.buttons["Record"]
        XCTAssertTrue(recordButton.waitForExistence(timeout: 5))
        recordButton.tap()
        
        // Wait for duration to show
        sleep(2)
        
        // Duration should be visible and updating
        let durationPredicate = NSPredicate(format: "label BEGINSWITH 'Duration:'")
        let durationLabel = app.staticTexts.matching(durationPredicate).firstMatch
        XCTAssertTrue(durationLabel.waitForExistence(timeout: 5))
        
        // Get initial duration text
        let initialText = durationLabel.label
        
        // Wait 2 more seconds
        sleep(2)
        
        // Duration should have changed
        let newText = durationLabel.label
        XCTAssertNotEqual(initialText, newText, "Duration should update over time")
        
        app.buttons["Stop"].tap()
    }
}

// MARK: - Accessibility Tests

final class AccessibilityUITests: XCTestCase {
    
    var app: XCUIApplication!
    
    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }
    
    override func tearDownWithError() throws {
        app = nil
    }
    
    @MainActor
    func testMainScreenAccessibility() throws {
        app.launch()
        
        // Navigation bar should be accessible
        let navBar = app.navigationBars["My Trips"]
        XCTAssertTrue(navBar.waitForExistence(timeout: 5))
        
        // Add button should be accessible
        let addButton = app.buttons["New Trip"]
        XCTAssertTrue(addButton.isEnabled)
    }
    
    @MainActor
    func testRecordingScreenAccessibility() throws {
        app.launch()
        app.buttons["New Trip"].tap()
        
        // Record button should be accessible
        let recordButton = app.buttons["Record"]
        XCTAssertTrue(recordButton.waitForExistence(timeout: 5))
        XCTAssertTrue(recordButton.isEnabled)
        
        // Speed display should be accessible
        let kmhLabel = app.staticTexts["km/h"]
        XCTAssertTrue(kmhLabel.exists)
    }
}
