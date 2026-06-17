import XCTest

struct ConversionLog: Codable {
    let inputAmount: String
    let result: String
    let timestamp: String
}

struct TestReport: Codable {
    let testName: String
    let date: String
    let entries: [ConversionLog]
}

final class MainViewController_Test: XCTestCase {
    
    let app = XCUIApplication()
    
    // Допустимые значения
    let goodAmount = "1234"
    let minAmount = "1"
    let midAmount = "50000"
    let maxAmount = "100000"
    
    // Недопустимые значения
    let badAmountZero = "0"
    let badMinusAmount = "-10"
    let moreThenMaxAmount = "100001"
    
    override func setUpWithError() throws {
        continueAfterFailure = false
        app.launch()
    }
    
    override func tearDownWithError() throws {
        app.terminate()
    }
    
    // MARK: - Основной тест — все значения с логированием
    
    func testConvertAndLogResponseTime() throws {
        
        let segControl = app.segmentedControls["currencySelector"]
        XCTAssertTrue(segControl.waitForExistence(timeout: 3), "Сегмент контроль не найден")
        
        var logs: [ConversionLog] = []
        
        // Допустимые значения — конвертируем EUR и GBP для каждого
        //let validAmounts = [goodAmount, minAmount, midAmount, maxAmount]
        let validAmounts = [goodAmount]
        var specialValidAmounts: [Int] = []
        for amount in 1...1000 {
            specialValidAmounts.append(amount * 10)
        }
        
        for amount in validAmounts {
            for currencyIndex in 0...1 {
                let currency = segControl.buttons.element(boundBy: currencyIndex).label
                segControl.buttons.element(boundBy: currencyIndex).tap()
                
                enterAmount(amount)
                
                let startTime = Date()
                let responseTime = tapConvertAndWait()
                let result = resultText()
                
                XCTAssert(result.contains(currency), "Результат не содержит \(currency) для суммы \(amount)")
                
                logs.append(ConversionLog(
                    inputAmount: amount.isEmpty ? "empty" : amount,
                    result: result,
                    timestamp: dateFormatter(date: startTime)))
                
//                logs.append(ConversionLog(
//                    currency: currency,
//                    inputAmount: amount,
//                    result: result,
//                    responseTimeSeconds: roundTime(responseTime),
//                    timestamp: dateFormatter(date: startTime),
//                    isValid: true
//                ))
                
                clearTextField()
            }
        }
        
        // Недопустимые значения — ошибка приходит мгновенно, без ожидания
        let invalidAmounts = [badAmountZero, badMinusAmount, moreThenMaxAmount, ""]
        
        for amount in invalidAmounts {
            for currencyIndex in 0...1 {
                let currency = segControl.buttons.element(boundBy: currencyIndex).label
                segControl.buttons.element(boundBy: currencyIndex).tap()
                
                enterAmount(amount)
                
                tapConvertAndWait()
                
                let startTime = Date()
                app.buttons["convertButton"].tap()
                let responseTime = Date().timeIntervalSince(startTime)
                let result = resultText()
                
                logs.append(ConversionLog(
                    inputAmount: amount.isEmpty ? "empty" : amount,
                    result: result,
                    timestamp: dateFormatter(date: startTime)))
                
//                logs.append(ConversionLog(
//                    currency: "-",
//                    inputAmount: amount.isEmpty ? "empty" : amount,
//                    result: result,
//                    responseTimeSeconds: roundTime(responseTime),
//                    timestamp: dateFormatter(date: startTime),
//                    isValid: false
//                ))
                
                XCTAssert(!result.contains(currency), "Значение \(amount) должно отсутствовать в результате конвертации")
                
                clearTextField()
            }
        }
        
        let report = TestReport(
            testName: "testConvertAndLogResponseTime",
            date: dateFormatter(date: Date()),
            entries: logs
        )
        
        try saveReport(report: report)
    }
    
    // MARK: - Граничные значения (допустимые)
    
    func testMinAmount() {
        enterAmount(minAmount)
        tapConvertAndWait()
        XCTAssertFalse(resultText().contains("valid"), "Сумма 1 должна быть допустимой")
    }
    
    func testMidAmount() {
        enterAmount(midAmount)
        tapConvertAndWait()
        XCTAssertFalse(resultText().contains("valid"), "Сумма 50000 должна быть допустимой")
    }
    
    func testMaxAmount() {
        enterAmount(maxAmount)
        tapConvertAndWait()
        XCTAssertFalse(resultText().contains("valid"), "Сумма 100000 должна быть допустимой")
    }
    
    // MARK: - Граничные значения (недопустимые)
    
    func testZeroAmount() {
        enterAmount(badAmountZero)
        app.buttons["convertButton"].tap()
        XCTAssertTrue(resultText().contains("valid"), "Ноль должен вернуть ошибку валидации")
    }
    
    func testMinusAmount() {
        enterAmount(badMinusAmount)
        app.buttons["convertButton"].tap()
        XCTAssertTrue(resultText().contains("valid"), "Отрицательная сумма должна вернуть ошибку валидации")
    }
    
    func testMoreThenMaxAmount() {
        enterAmount(moreThenMaxAmount)
        app.buttons["convertButton"].tap()
        XCTAssertTrue(resultText().contains("valid"), "Сумма больше 100000 должна вернуть ошибку валидации")
    }
    
    func testEmptyAmount() {
        app.buttons["convertButton"].tap()
        XCTAssertTrue(resultText().contains("valid"), "Пустое поле должно вернуть ошибку валидации")
    }
    
    // MARK: - Хелперы
    
    @discardableResult
    private func tapConvertAndWait() -> Double {
        let convertBtn = app.buttons["convertButton"]
        let startTime = Date()
        convertBtn.tap()
        let buttonEnabled = NSPredicate(format: "isEnabled == true")
        expectation(for: buttonEnabled, evaluatedWith: convertBtn)
        waitForExpectations(timeout: 10)
        return Date().timeIntervalSince(startTime)
    }
    
    private func enterAmount(_ amount: String) {
        let textField = app.textFields["amountTextField"]
        XCTAssertTrue(textField.waitForExistence(timeout: 3), "Текстовое поле не найдено")
        textField.tap()
        textField.tap(withNumberOfTaps: 3, numberOfTouches: 1)
        textField.typeText(amount)
    }
    
    private func clearTextField() {
        let textField = app.textFields["amountTextField"]
        sleep(1)
        textField.tap()
        textField.tap(withNumberOfTaps: 3, numberOfTouches: 1)
        textField.typeText(XCUIKeyboardKey.delete.rawValue)
    }
    
    private func resultText() -> String {
        return app.staticTexts["resultLabel"].label
    }
    
    private func roundTime(_ time: Double) -> Double {
        return (time * 100).rounded() / 100
    }
    
    private func dateFormatter(date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd.MM.yyyy HH:mm:ss"
        return formatter.string(from: date)
    }
    
    private func saveReport(report: TestReport) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let jsonData = try encoder.encode(report)
        
        let fileManager = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        print(fileManager)
        
        try jsonData.write(to: fileManager)
        
        let attachment = XCTAttachment(data: jsonData, uniformTypeIdentifier: "public.json")
        attachment.name = "ConversionTestReport.json"
        attachment.lifetime = .keepAlways
        add(attachment)
        
        print("Attachmen dobavlen")
        
        if let jsonString = String(data: jsonData, encoding: .utf8) {
            print("JSON-отчёт:\n\(jsonString)")
        }
    }
}
