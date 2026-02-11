WITH rfm AS (
    SELECT 
        CT.CUSTOMERID, 
        TRUNC(DATE '2022-09-01') - TRUNC(MAX(PURCHASE_DATE)) AS RECENCY,  
        ROUND(COUNT(*) / (MONTHS_BETWEEN(MAX(PURCHASE_DATE), CR.CREATED_DATE)/12), 2) AS FREQUENCY,
        ROUND(SUM(GMV) / (MONTHS_BETWEEN(MAX(PURCHASE_DATE), CR.CREATED_DATE)/12), 2) AS MONETARY
    FROM CUSTOMER_TRANSACTION CT
    JOIN CUSTOMER_REGISTERED CR 
    ON CT.CUSTOMERID = CR.ID
    GROUP BY CT.CUSTOMERID, CR.CREATED_DATE -- Filter customer has no purchase
    HAVING SUM(GMV) > 0  
),
rn AS (
    SELECT 
        rfm.*,
        ROW_NUMBER() OVER (ORDER BY RECENCY ASC) AS RECENCY_RN,  -- Low Recency is put up first
        ROW_NUMBER() OVER (ORDER BY FREQUENCY DESC) AS FREQUENCY_RN,  -- High Frequency is put up first 
        ROW_NUMBER() OVER (ORDER BY MONETARY DESC) AS MONETARY_RN  -- High Monetary is put up first
    FROM rfm
),
stats AS (
    SELECT 
        MAX(RECENCY_RN) as max_rec,
        MAX(FREQUENCY_RN) as max_freq,
        MAX(MONETARY_RN) as max_mon
    FROM rn
)
SELECT 
    rn.*,
    CASE 
        WHEN RECENCY_RN <= max_rec * 0.25 THEN '4'  -- Top 25% having most recent transaction
        WHEN RECENCY_RN <= max_rec * 0.50 THEN '3'
        WHEN RECENCY_RN <= max_rec * 0.75 THEN '2'
        ELSE '1'  
    END AS RECENCY_SCORE,
    
    CASE 
        WHEN FREQUENCY_RN <= max_freq * 0.25 THEN '4'  -- Top 25% having most frequency
        WHEN FREQUENCY_RN <= max_freq * 0.50 THEN '3'
        WHEN FREQUENCY_RN <= max_freq * 0.75 THEN '2'
        ELSE '1'  
    END AS FREQUENCY_SCORE,
    
    CASE 
        WHEN MONETARY_RN <= max_mon * 0.25 THEN '4'  -- Top 25% spend the most
        WHEN MONETARY_RN <= max_mon * 0.50 THEN '3'
        WHEN MONETARY_RN <= max_mon * 0.75 THEN '2'
        ELSE '1'  
    END AS MONETARY_SCORE
FROM rn, stats;