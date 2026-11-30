namespace creditbridgebackend.Enums
{
    public enum TransactionType
    {
        Unknown = 0,
        PeerToPeer = 1,      // Send / Receive to another person
        MerchantPayment = 2,// Pay merchant / Till / POS
        BillPayment = 3,    // ZESA, ZINWA, DSTV, etc
        Airtime = 4,        // Airtime or Data
        CashOut = 5,        // Withdrawal / Cash out
        CashIn = 6,         // Deposit / Cash in
        BankTransfer = 7,   // EcoCash ↔ Bank, Bank ↔ Bank
        Fees = 8,           // Charges / Levy
        Reversal = 9        // Reversed / Failed & reversed
    }
}
