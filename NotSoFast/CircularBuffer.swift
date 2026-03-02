//
//  CircularBuffer.swift
//  NotSoFast
//
//  Efficient circular buffer for fixed-capacity collections with O(1) append and removal.
//

import Foundation

/// Efficient circular buffer for fixed-capacity collections with O(1) append and removal
struct CircularBuffer<T> {
    private var buffer: [T?]
    private var head: Int = 0
    private var tail: Int = 0
    private(set) var count: Int = 0
    let capacity: Int
    
    init(capacity: Int) {
        precondition(capacity > 0, "CircularBuffer capacity must be greater than 0")
        self.capacity = capacity
        self.buffer = [T?](repeating: nil, count: capacity)
    }
    
    mutating func append(_ element: T) {
        buffer[tail] = element
        tail = (tail + 1) % capacity
        
        if count == capacity {
            // Buffer is full, advance head (overwrite oldest)
            head = (head + 1) % capacity
        } else {
            count += 1
        }
    }
    
    func toArray() -> [T] {
        guard count > 0 else { return [] }
        var result: [T] = []
        result.reserveCapacity(count)
        var index = head
        for _ in 0..<count {
            if let element = buffer[index] {
                result.append(element)
            }
            index = (index + 1) % capacity
        }
        return result
    }
    
    mutating func clear() {
        buffer = [T?](repeating: nil, count: capacity)
        head = 0
        tail = 0
        count = 0
    }
}
