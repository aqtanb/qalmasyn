import Foundation


extension Listing {
    /// Цены, до которых товар может подешеветь: от текущей до минимальной, по убыванию.
    /// Например, при текущей 1200, шаге 300 и минимуме 700: [1200, 900, 700].
    var reachablePrices: [Int] {
        guard dropStep > 0 else { return [currentPrice] }

        var prices: [Int] = []
        var price = currentPrice
        while price > minPrice {
            prices.append(price)
            price -= dropStep
        }
        prices.append(minPrice)
        return prices
    }

    
    func dateWhenPrice(reaches target: Int) -> Date? {
        if currentPrice <= target {
            return Date()
        }
        guard dropStep > 0, target >= minPrice else {
            return nil
        }

        // Сколько снижений нужно: (исходная − цель) / шаг, с округлением вверх
        let dropsNeeded = Int((Double(startPrice - target) / Double(dropStep)).rounded(.up))
        let minutes = dropsNeeded * max(1, dropEveryMinutes)
        let date = createdAt.addingTimeInterval(TimeInterval(minutes * 60))
        return date <= pickupUntil ? date : nil
    }
}
