# RedFlag — SQL Fraud Detection Engine 🚩

A rule-based **fraud detection engine built purely in MySQL**, designed to detect suspicious transaction behavior across a simulated Indian payment-aggregator dataset of **200,000+ transactions**.

## 📖 Overview
Financial fraud rarely follows a single pattern. Fraudsters exploit transaction velocity, test stolen cards with micro-amounts, structure payments below regulatory thresholds, abuse refunds, operate mule accounts, and take over dormant accounts.

This project demonstrates how 12 distinct fraud patterns can be identified using **SQL alone**—without machine learning—as a fast, explainable, and auditable first line of defense.

[💾 Download the Dataset Here](https://drive.google.com/file/d/1zfeWtg6VlltTSo_-fGUxbskcdve9l9FO/view?usp=sharing)

---

## 📊 Dataset Summary

| Attribute              | Details                               |
| :--------------------- | :------------------------------------ |
| **Total Transactions** | 200,000+                              |
| **Time Period**        | January – June 2024                   |
| **Users**              | ~14,500                               |
| **Merchants**          | 800                                   |
| **Cities**             | 20 Indian cities                      |
| **Transaction Status** | `SUCCESS`, `FAILED`                   |
| **Payment Modes**      | `UPI`, `CARD`, `NETBANKING`, `WALLET` |
| **Transaction Types**  | `DEBIT`, `CREDIT`, `REFUND`           |

<p align="center">
  <img src="Screenshots/database_schema.png" alt="MySQL Database Schema" width="600">
</p>

---

## 🛠️ Key SQL Concepts Demonstrated
- **Aggregations & Ratios:** `GROUP BY`, `HAVING`, `SUM(CASE WHEN ...)`
- **Window Functions:** `LAG()`, `ROW_NUMBER()`, `PARTITION BY`
- **Self-Joins:** Time-bound correlated joins using exact second-level checks (`TIMESTAMPDIFF(SECOND, ...)`)
- **CTEs (Common Table Expressions):** Multi-stage pipelines for merchant collusion, dormancy, velocity spikes, and geo-impossibility

---

## 📈 Expected vs. Detected Summary

| Pattern | Detection Signature | Expected Result | Detected Results |
| :------ | :------------------ | :-------------- | :--------------- |
| **P1**  | 30+ transactions/day | ~50 | 50 user-days |
| **P2**  | 15+ exact round-amount transactions | 25 | 25 users |
| **P3**  | 30+ transactions under ₹10/day | 20 | 20 user-days |
| **P4**  | FAILED then SUCCESS within 120 seconds (same amount) | 25 | 25 users |
| **P5**  | ≥30 txns & ≥80% between 2–5 AM | 20 | 20 users |
| **P6**  | CREDIT followed by ≥70% DEBIT drain within 30 mins | 30 | 30 users |
| **P7**  | ≥20 txns & >40% refunds | 24–25 | 24 users |
| **P8**  | Top 5 users >60% merchant volume | 15 | 15 merchants |
| **P9**  | 10+ transactions at ₹9,999.00 | 20 | 20 users |
| **P10** | 90+ day gap + 15+ post-gap transactions | 25–27 | 26 users |
| **P11** | Peak ≥20 & >5× 6-month average | 35–45 | 84 users |
| **P12** | Different cities within 60 minutes | 15 | 80 events (15 unique users) |

---

## 📸 Visual Proof of Execution

| Velocity & Automation | Account Behaviors | Complex Joins & Geography |
| :---: | :---: | :---: |
| <img src="Screenshots/pattern1_velocity.png" width="250"><br>_Pattern 1: Velocity Fraud_ | <img src="Screenshots/pattern5_odd_hours.png" width="250"><br>_Pattern 5: Odd Hours_ | <img src="Screenshots/pattern9_structuring.png" width="250"><br>_Pattern 9: Structuring_ |
| <img src="Screenshots/pattern2_round_amounts.png" width="250"><br>_Pattern 2: Round Amounts_ | <img src="Screenshots/pattern6_mule_accounts.png" width="250"><br>_Pattern 6: Mule Accounts_ | <img src="Screenshots/pattern10_dormant_active.png" width="250"><br>_Pattern 10: Dormant AC_ |
| <img src="Screenshots/pattern3_card_testing.png" width="250"><br>_Pattern 3: Card Testing_ | <img src="Screenshots/pattern7_refund_abuse.png" width="250"><br>_Pattern 7: Refund Abuse_ | <img src="Screenshots/pattern11_velocity_spike.png" width="250"><br>_Pattern 11: Velocity Spike_ |
| <img src="Screenshots/pattern4_failed_then_success.png" width="250"><br>_Pattern 4: Failed → Success_ | <img src="Screenshots/pattern8_merchant_collusion.png" width="250"><br>_Pattern 8: Merchant Collusion_ | <img src="Screenshots/pattern12_geographic_impossibility.png" width="250"><br>_Pattern 12: Geo Impossibility_ |

---

## 📁 Repository Structure

```text
RedFlag/
├── README.md
├── RedFlag_Vedant.sql
└── Screenshots/
    ├── database_schema.png
    ├── pattern1_velocity.png
    ├── pattern2_round_amounts.png
    ├── pattern3_card_testing.png
    ├── pattern4_failed_then_success.png
    ├── pattern5_odd_hours.png
    ├── pattern6_mule_accounts.png
    ├── pattern7_refund_abuse.png
    ├── pattern8_merchant_collusion.png
    ├── pattern9_structuring.png
    ├── pattern10_dormant_active.png
    ├── pattern11_velocity_spike.png
    └── pattern12_geographic_impossibility.png
