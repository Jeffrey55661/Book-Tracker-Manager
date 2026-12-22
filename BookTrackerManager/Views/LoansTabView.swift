//
//  LoansTabView.swift
//  BookTrackerManager
//
//  Created by Jeffrey Chiang on 2026-02-10.
//

import SwiftUI

struct LoansTabView: View {
    
    @Environment(\.managedObjectContext) private var context
    @EnvironmentObject private var holder: LibraryHolder

    var body: some View {
        NavigationStack {
            if holder.loans.isEmpty {
                Text("No loans found.")
            } else {
                List {
                    ForEach(holder.loans) { loan in
                        LoanCardRow(
                            loan: loan,
                            onReturn: { holder.returnLoan(loan, context) }
                        )
                    }
                }
            }
        }
        .navigationTitle("Loans")
        .onAppear { holder.refreshLoans(context) }
    }
}

private struct LoanCardRow: View {
    
    let loan: Loan
    let onReturn: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    
                    Text(loan.book?.title ?? "")
                        .font(.headline)

                    Text("By: \(loan.book?.author ?? "")")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    Text("Member: \(loan.member?.name ?? "")")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()

                VStack(alignment: .leading, spacing: 2) {
                    
                    Text("Borrowed at: \(loan.borrowedAt!.formatted(date: .abbreviated, time: .omitted))")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Text("Due at: \(loan.dueAt!.formatted(date: .abbreviated, time: .omitted))")
                        .font(.caption)
                        .foregroundStyle(
                            LoanStatusHelper.status(for: loan) == .overdue
                            ? .red
                            : .secondary
                        )

                    if let returned = loan.returnedAt {
                        Text("Returned at: \(returned.formatted(date: .abbreviated, time: .omitted))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            HStack {
                
                Text("Status:")
                Text(LoanStatusHelper.status(for: loan).rawValue)
                    .foregroundStyle(
                        LoanStatusHelper.status(for: loan) == .active ? .green :
                        LoanStatusHelper.status(for: loan) == .returned ? .blue :
                        .red
                    )

                Spacer()

                if loan.returnedAt == nil {
                    Button("Return Book") {
                        onReturn()
                    }
                }
            }
            .padding(.vertical, 6)
        }
        .listRowBackground(Color.white)
    }
}
