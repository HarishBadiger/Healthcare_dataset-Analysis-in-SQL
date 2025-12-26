select * from healthcare_data;

/* Find the percentage of male vs female patients.*/
with cte as (
select gender
,count(Gender)over(partition by gender) as Gender_wise_count
,count(Gender)over() as Overall_count
from healthcare_data)
,cte2 as (
select distinct gender,Gender_wise_count,Overall_count
from cte)
select *,cast((Gender_wise_count*1.0/Overall_count)*100 as decimal(5,2)) as percentage_contribution
from cte2;

with gender_cnt as (
select count(*) as cnt, gender
from healthcare_data
group by gender)
select gender,concat(cast(cnt*100.0/(select count(*) from healthcare_data) as decimal(5,2)),'%') as percentage_contribution
from gender_cnt;

/* Which age group has the highest number of hospital visits? */
select top 1 Age,count(*) as cnt
from healthcare_data
group by Age
order by cnt desc;

/* List the top 5 diagnosis by patient count. */
select Medical_Condition,count(Name) as cnt
from healthcare_data
group by Medical_Condition;

/*Identify patients who have more than one chronic condition. */
select Upper(Name) as Patient_Name,count(Medical_Condition) as cnt
from healthcare_data
group by Name
having count(*)>1;

/* Calculate the average length of stay by Medical_Condtition. */
with cte as (
select Upper(Name) as Patient_Name,Medical_Condition,DATEDIFF(DAY,Date_of_Admission,Discharge_Date) as days_in_diff
from healthcare_data)
select Medical_Condition, AVG(days_in_diff) avg_days
from cte
group by Medical_Condition;

/* Which hospital had the highest number of admissions last year? */
select top 1 count(*) as cnt, hospital
from healthcare_data
where YEAR(date_of_admission)=2024
group by hospital
order by cnt desc;

/* 🧪 Lab Results (CASE, Aggregations) */

/* Calculate the percentage of Normal vs Abnormal lab results. */
select 'Percentage_contribution' as Results
,concat(cast(SUM(case when test_results = 'Normal' then 1 else null end)*100.0/(select count(test_results) from healthcare_data) as decimal(5,2)),'%') as Normal_results
,concat(cast(SUM(case when test_results = 'Abnormal' then 1 else null end)*100.0/(select count(test_results) from healthcare_data) as decimal(5,2)),'%') as Abnormal_results
from healthcare_data;

/* Identify the top 5 lab tests with the highest abnormal rate. */
with cte as (
select Medical_Condition,count(*) as cnt
from  healthcare_data
where test_results= 'Abnormal'
group by Medical_Condition)
,cte2 as (
select *, DENSE_RANK()over(order by cnt desc) as rnk
from cte)
select * from cte2 where rnk<=5;

/* Find patients with multiple abnormal lab results. */
select UPPER(Name) as Patient_name, count(Medical_condition) as cnt
from healthcare_data
where Test_Results = 'Abnormal'
group by UPPER(Name)
having count(Medical_condition)>1
order by cnt desc;

/* Compare abnormal lab result rates by age group. */
with cte as (
select Upper(Name) as Patient_Name 
,Age
,case when Age >80              then 'Above 80'
	  when Age >60 and Age <=80 then 'Between 60 and 80'
	  when Age >40 and Age <=60 then 'Between 40 and 60'
	  when Age >20 and Age <=40 then 'Between 20 and 40'
	  when Age >0  and Age <=20 then 'Between 0 and 20'
 end as Age_group
,Test_Results
from healthcare_data
where Test_Results = 'Abnormal')
select Age_group , Count(*) as cnt
from cte 
group by age_group;

/* Identify Medical_Condtition associated with longer hospital stays */.
with cte as (
select UPPER(Name) as patient_Name
,Admission_Type
,Discharge_Date
,DATEDIFF(DAY,Date_of_Admission,Discharge_Date) as Days_Stayed
,Medical_Condition
from healthcare_data)
,cte2 as (
select Medical_Condition,SUM(Days_Stayed) as Days_Stayed
from cte 
group by Medical_condition)
select *, DENSE_RANK()over(order by Days_stayed desc) as rnk
from cte2;

/* 💊 Medication Analysis (JOINs, COUNT, DISTINCT) */

/* List the most prescribed medications.*/
select top 1 count(*) as cnt,Medication
from healthcare_data
group by Medication
order by cnt desc;

/* Find patients prescribed more than 3 medications. */
select UPPER(Name) as Patient_name,count(distinct Medication) as cnt
from healthcare_data
group by UPPER(Name)
having count(distinct Medication)>3;

/*Identify the top 5 most expensive diagnoses.*/
select top 5 Medical_Condition,max(Billing_Amount) as max_billing
from healthcare_data
group by Medical_Condition
order by max_billing desc;

/*Rank hospitals by total treatment cost.*/
with cte as (
select hospital,SUM(Billing_Amount) as Total_Billing
from healthcare_data
group by hospital)
select *,DENSE_RANK()over(order by Total_Billing desc) as rnk from cte;

/* Show year-over-year admission growth. */
with cte as (
select YEAR(Date_of_Admission) as Year_Admission, count(*) as Total_Admission
from healthcare_data
group by YEAR(Date_of_Admission))
,cte2 as (
select *,lag(Total_Admission,1,Total_Admission)over(order by Year_Admission) as Prev_total
from cte)
select *,concat(cast((Total_Admission-Prev_total)*100.0/Prev_total as decimal(5,2)),'%') as Pct_change 
from cte2;

/* Calculate rolling 3-month average admissions. */
with cte as (
select YEAR(Date_of_Admission) as Year_Admission,MONTH(Date_of_Admission) as Month_Admission
,SUM(Billing_Amount) as Total_Sum
from healthcare_data
group by YEAR(Date_of_Admission),MONTH(Date_of_Admission))
select *,sum(Total_Sum)over(order by Year_Admission,Month_Admission rows 
between 2 preceding and current row) as rolling_sum
from cte;

/* Find months with highest patient volume. */
select month(Date_of_Admission) as Month_admission, count(*) as Patients_count
from healthcare_data
group by month(Date_of_Admission)
order by Patients_count;