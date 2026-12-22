//
//  Helper.swift
//  BookTrackerManager
//
//  Created by Jeffrey Chiang on 2026-02-10.
//

import Foundation

enum LoanStatus: String {
    case active = "Active"
    case returned = "Returned"
    case overdue = "Overdue"
}

struct LoanStatusHelper {
    
    static func status(for loan: Loan) -> LoanStatus {
        
        if loan.returnedAt != nil {
            return .returned
        }
        if let dueDate = loan.dueAt,
           loan.returnedAt == nil,
           dueDate < Date() {
            return .overdue
        }
        
        return .active
    }
}

