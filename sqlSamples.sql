--select dx_id,dx_name,CURRENT_ICD9_LIST, CURRENT_ICD10_LIST from clarity_edg ce where CURRENT_ICD9_LIST like '427I49%'
--DX_NAME like '%cardiac arrest%' order by CURRENT_ICD9_LIST  I46%,I49.01

-- all cardiac arrests by ICD or CC

--add otehr items
set nocount on;

declare @startdt as datetime = '8/16/2016';
declare @enddt as datetime = '3/26/2023' ;
DROP TABLE IF EXISTS tempdb..#main;
DROP TABLE IF EXISTS tempdb..#main2;
DROP TABLE IF EXISTS tempdb..#pmh;


select * into #main2 from (
select fed.pat_enc_Csn_id csn2, fed.pat_id pid, adt_arrival_dttm,
fed.ed_disposition_c,fed.ACUITY_LEVEL_C esi,peh.disch_disp_c hospdc,pat_mrn_id mrn,
case when fed.first_emergency_department_ID like '3050047' then 'TUH-ED' when
fed.first_emergency_department_ID like '3050038' then 'EH-ED' when
fed.first_emergency_department_ID like '3050047' then 'JH-ED' else 'oth' end as ED_Site,
case when fed.ED_DISPOSITION_C in('3','10') then 'adm' when fed.ED_DISPOSITION_C in('1')  then 'DC'
when fed.ED_DISPOSITION_C in('2') then 'transfer' when fed.ED_DISPOSITION_C in('4') then 'AMA'
when fed.ED_DISPOSITION_C in('8') then 'exp' else 'Oth' end Dispo
, fed.ED_DEPARTURE_DTTM deptm,[hosp_admsn_time] hatm1,coalesce(hosp_disch_time,getdate()) hdtm1  ,
 (select top 1 zps.name from ZC_PAT_SERVICE ZPS where  peh.HOSP_SERV_C = zps.HOSP_SERV_C ) hosp_serv_nm,
    datediff(yy,birth_date,fed.adt_arrival_dttm) as encage,

 (Select top 1 Name from   ZC_SEX zs where zs.INTERNAL_ID = (Select top 1 sex_c from Patient where patient.pat_id = peh.pat_id)) gender,

(SELECT DX_NAME  + ', ' AS 'data()'   FROM            PAT_ENC_DX INNER JOIN
  PAT_ENC AS JJ ON PAT_ENC_DX.PAT_ENC_CSN_ID = JJ.PAT_ENC_CSN_ID INNER JOIN
CLARITY_EDG ON PAT_ENC_DX.DX_ID = CLARITY_EDG.DX_ID
WHERE        (JJ.PAT_ENC_CSN_ID = csn ) FOR XML PATH('')) as DX_name

(
SELECT comp_name + ': ' + ord_result + ', ' AS 'data()'   FROM
(
select orr.ORDER_PROC_ID, cast(ord_value as varchar(25)) ord_result,or0229r.component_ID,
(select external_name from  clarity_component cc where cc.component_id = orr.component_ID ) comp_name

  from ORDER_RESULTS orr where orr.ORDER_PROC_ID = opi) ff
   FOR XML PATH('')
   ) UDS_results

select fed.PAT_ID pid,fed.pat_enc_csn_id csnf,fed.ed_disposition_c,
fed.first_emergency_department_ID,fed.adt_arrival_dttm,fed.ed_disposition_dttm,fed.ed_departure_dttm,
(select top 1 order_proc_id from order_proc op where op.proc_id in ('64574','109153','207888')
and op.LAB_STATUS_C = '3' and op.ORDER_STATUS_C = '5'

) OPI,
(select CRV.REASON_VISIT_NAME DX_NAME from CL_RSN_FOR_VISIT CRV where crv.REASON_VISIT_ID in ('462','160088')

select top 1 ENC_REASON_ID from PAT_ENC_RSN_VISIT ped where fed.pat_enc_csn_id = ped.pat_enc_csn_id and ENC_REASON_ID in ('462','160088'))) XXCC,

REPLACE((SELECT DX_NAME + ', ' AS 'data()'
 FROM            dbo.PAT_ENC_DX INNER JOIN0229
  dbo.PAT_ENC AS JJ ON dbo.PAT_ENC_DX.PAT_ENC_CSN_ID = JJ.PAT_ENC_CSN_ID INNER JOIN
dbo.CLARITY_EDG ON dbo.PAT_ENC_DX.DX_ID = dbo.CLARITY_EDG.DX_ID
WHERE        (JJ.PAT_ENC_CSN_ID = fed.PAT_ENC_CSN_ID and DX_ED_YN is not null)
FOR XML PATH('')),'>',' ') as DXlist
from
f_ed_encounters fed join pat_enc_dx ped on fed.PAT_ENC_CSN_ID = ped.PAT_ENC_CSN_ID
where ped.dx_id in ((
select dx_id from clarity_edg ced where ced.CURRENT_ICD10_LIST like 'I46%'

))




USE [IP_REPORTING]
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


/**********************************************************************************************************************************************

*******************************************************************************************************************************************************/
ALTER PROCEDURE [dbo].[TSP_ASAP_ACGME_PROV_FOLLOWUPS]  @StartDt DATETIME,  @EndDt DATETIME
AS


if object_id('tempdb..#dxteam') is not null
drop table #dxteam;
   if object_id('tempdb..#icu') is not null
drop table #icu;
      if object_id('tempdb..#exp') is not null
drop table #exp;
      if object_id('tempdb..#readm') is not null
drop table #readm;
      if object_id('tempdb..#flag') is not null
drop table #flag;
      if object_id('tempdb..#sde') is not null
drop table #sde;

declare @NAME as varchar(100) = '%';
WITH CTE_EXP AS (
    SELECT CSNID, ED2ICU, CAT_NAME, DX_NAME, TxTeam
    FROM (
        SELECT
            PEH.PAT_ENC_CSN_ID AS CSNID,
            'Expired this Encounter' AS CAT_NAME,
            '0' AS ED2ICU,
            'QQ' AS DX_NAME,
            (
                SELECT COALESCE(
                    STUFF((
                        SELECT ', ' + name
                        FROM CLARITY..trtteam_audit ttt
                        INNER JOIN CLARITY..clarity_emp
                        ON ttt.tt_provider_id = CLARITY..clarity_emp.prov_id
                        OR ttt.tt_provider_id = CLARITY..clarity_emp.user_id
                        WHERE ttt.pat_enc_csn_id = PEH.PAT_ENC_CSN_ID
                        AND tt_ed_prov_yn = 'y'
                        ORDER BY name
                        FOR XML PATH('')
                    ), 1, 2, ''),
                    ''
                )
            ) AS TxTeam
        FROM CLARITY..PAT_ENC_HSP PEH
        JOIN CLARITY..F_ED_ENCOUNTERS AS F_ED_ENCOUNTERS_11
            ON PEH.PAT_ENC_CSN_ID = F_ED_ENCOUNTERS_11.PAT_ENC_CSN_ID
        WHERE (PEH.ADT_ARRIVAL_time BETWEEN @STARTDT AND @ENDDT)
            AND (PEH.disch_disp_c IN (20,301,302,303,304,305,40,41,42))
            AND (NOT (PEH.ED_DISPOSITION_C = '8'))
    ) AS FF
    WHERE TxTeam LIKE '%' + @NAME + '%'
)

select * into #exp from cte_exp;
WITH CTE_DX as (
SELECT CSNID,ED2ICU,CAT_NAME,'' as DX_NAME,TxTeam
From (
SELECT DISTINCT  PEH.PAT_ENC_CSN_ID as CSNID,
'Diagnosis based criteria' AS CAT_NAME ,'0' AS ED2ICU,

 COALESCE((
SELECT STRING_AGG(name, ', ') WITHIN GROUP (ORDER BY name)
FROM CLARITY..trtteam_audit
INNER JOIN CLARITY..clarity_emp
ON CLARITY..trtteam_audit.tt_provider_id = CLARITY..clarity_emp.prov_id
OR CLARITY..trtteam_audit.tt_provider_id = CLARITY..clarity_emp.user_id
WHERE CLARITY..trtteam_audit.pat_enc_csn_id = peh.pat_enc_csn_id
AND tt_ed_prov_yn = 'y'
), '') AS txteam


FROM    CLARITY..PAT_ENC_DX ped join CLARITY..CLARITY_EDG CE ON ped.DX_ID = CE.DX_ID INNER JOIN
        CLARITY..PAT_ENC_HSP AS PEH ON ped.PAT_ENC_CSN_ID = PEH.PAT_ENC_CSN_ID
WHERE  (peh.adt_arrival_time BETWEEN @StartDt AND @EndDt AND CE.CURRENT_ICD10_LIST IS NOT NULL)
AND (
(CE.CURRENT_ICD10_LIST IN ('G83.4', 'M72.6', 'I71.03', 'K35.32', 'K35.890', 'K35.33', 'K37', 'K35.80', 'K35.30', 'K36') OR
CE.CURRENT_ICD10_LIST LIKE 'K55.0%' OR
CE.CURRENT_ICD10_LIST LIKE 'K55.9%' OR
CE.CURRENT_ICD10_LIST LIKE 'I60%' OR
CE.DX_NAME LIKE '%dissect%' OR
CE.DX_NAME LIKE '%meningitis%' OR
CE.DX_NAME LIKE '%pulmonary emboli%' OR
CE.DX_NAME LIKE '%appendicit%' OR
CE.DX_NAME LIKE '%pseudotumor%' OR
CE.DX_NAME LIKE '%spinal epidural%' OR
CE.DX_NAME LIKE '%perforated%' OR
(CE.DX_NAME LIKE '%myocard% infarction%' and CE.DX_NAME not  LIKE '%Rule%myocard%infarction%' and CE.DX_NAME not  LIKE '%old%myocard%infarction%') )
) ) FFF  Where TxTeam like '%' + @NAME + '%'
)

select * into #dxteam from cte_Dx ;

with CTE_ICU as (
SELECT  CSNID,Min(EDICU) as ED2ICU,CAT_NAME,DX_NAME,TxTeam From (
SELECT        FED.PAT_ENC_CSN_ID as CSNID,DATEDIFF(hh,FED.ED_DEPARTURE_DTTM, ICUL.IN_DTTM) AS EDICU,'ICU Upgrade' AS CAT_NAME ,'QQ' as DX_NAME,
 COALESCE((
SELECT STRING_AGG(name, ', ') WITHIN GROUP (ORDER BY name)
FROM CLARITY..trtteam_audit
INNER JOIN CLARITY..clarity_emp
ON CLARITY..trtteam_audit.tt_provider_id = CLARITY..clarity_emp.prov_id
OR CLARITY..trtteam_audit.tt_provider_id = CLARITY..clarity_emp.user_id
WHERE CLARITY..trtteam_audit.pat_enc_csn_id = fed.pat_enc_csn_id
AND tt_ed_prov_yn = 'y'
), '') AS txteam

FROM CLARITY..F_PAT_ICU_LOCATION ICUL join CLARITY..F_ED_ENCOUNTERS FED ON ICUL.PAT_ENC_CSN_ID = FED.PAT_ENC_CSN_ID and fed.first_emergency_department_id in ('3050047','3050038', '3050218')
 WHERE (FED.ADT_ARRIVAL_DTTM BETWEEN @StartDt AND @EndDt) AND (FED.ED_DISPOSITION_C <> '8')
  AND (ICUL.DEPARTMENT_ID IN ('3050013', '3050045', '3050005', '3050014','3050020','3050016','3050008','200308', '3050002', '3050010', '3050222')
  ) AND
  (DATEDIFF(hh, FED.ED_DEPARTURE_DTTM,ICUL.IN_DTTM) BETWEEN '5' AND '168')) as FF  --7days
Where TxTeam like '%' + @NAME + '%'
 GROUP BY CSNID,CAT_NAME,DX_NAME,TxTeam
	 )
select * into #icu from cte_icu ;

With CTE_READM as (
SELECT CSNIDA,CSNIDD,ED2ICU,CAT_NAMEA,CAT_NAMED,DX_NAME,TxTeam From (
SELECT       F_ED_ENCOUNTERS_11.PAT_ENC_CSN_ID as CSNIDA, 'Admitted after DC' AS CAT_NAMEA ,
F_ED_ENCOUNTERS_11.PREV_HSP_PAT_ENC_CSN_ID as CSNIDD, 'DC and Return Admit' AS CAT_NAMED,
'0' AS ED2ICU,'QQ' as DX_NAME,

 COALESCE((
SELECT STRING_AGG(name, ', ') WITHIN GROUP (ORDER BY name)
FROM CLARITY..trtteam_audit
INNER JOIN CLARITY..clarity_emp
ON CLARITY..trtteam_audit.tt_provider_id = CLARITY..clarity_emp.prov_id
OR CLARITY..trtteam_audit.tt_provider_id = CLARITY..clarity_emp.user_id
WHERE CLARITY..trtteam_audit.pat_enc_csn_id = peh.pat_enc_csn_id
AND tt_ed_prov_yn = 'y'
), '') AS txteam

  FROM CLARITY..PAT_ENC_HSP peh INNER JOIN  CLARITY..F_ED_ENCOUNTERS AS F_ED_ENCOUNTERS_11 ON peh.PAT_ENC_CSN_ID = F_ED_ENCOUNTERS_11.PAT_ENC_CSN_ID AND F_ED_ENCOUNTERS_11.first_emergency_department_id in ('3050047','3050038', '3050218')
  Where (F_ED_ENCOUNTERS_11.ED_DISPOSITION_C In('3','10')) AND (ADT_ARRIVAL_DTTM BETWEEN @StartDt AND @EndDt)  AND
 (PREV_HSP_ENC_ED_YN = 'Y') AND (PREV_HSP_ENC_INPATIENT_YN = 'N') AND (PREV_HSP_ENC_HOURDIFF between 12 AND 168)
 ) as FF Where TxTeam like '%' + @NAME + '%' )

 select * into #readm from cte_readm;


with CTE_SDE as (
select hlv_id,element_id, cur_value_datetime ,contact_serial_num csnsd
FROM            CLARITY..SMRTDTA_ELEM_DATA  sed
Where    sed.ELEMENT_ID LIKE 'TUHSED#178'
)
select * into #sde from cte_sde;

with cte_flag as (
SELECT CSNID,ED2ICU,CAT_NAME,DX_NAME,TxTeam

 From ( SELECT FED_2.PAT_ENC_CSN_ID as CSNID,
 (Select top 1 csnsd from #sde csd where csd.csnsd = FED_2.PAT_ENC_CSN_ID) flagged,

 'Flagged_to_Follow_up' AS CAT_NAME ,'0' AS ED2ICU,'QQ' as DX_NAME,

            (
                SELECT COALESCE(
                    STUFF((
                        SELECT ', ' + name
                        FROM CLARITY..trtteam_audit ttt
                        INNER JOIN CLARITY..clarity_emp
                        ON ttt.tt_provider_id = CLARITY..clarity_emp.prov_id
                        OR ttt.tt_provider_id = CLARITY..clarity_emp.user_id
                        WHERE ttt.pat_enc_csn_id = fed_2.PAT_ENC_CSN_ID
                        AND tt_ed_prov_yn = 'y'
                        ORDER BY name
                        FOR XML PATH('')
                    ), 1, 2, ''),
                    ''
                )
            ) AS TxTeam

FROM   CLARITY..F_ED_ENCOUNTERS  FED_2

Where (FED_2.ED_DISPOSITION_C In('3','10')) AND (FED_2.ADT_ARRIVAL_DTTM BETWEEN @StartDt AND @EndDt) AND fed_2.first_emergency_department_id in ('3050047','3050038', '3050218')
--AND        (SMRTDTA_ELEM_DATA.CONTEXT_NAME LIKE 'ENCOUNTER') AND (SMRTDTA_ELEM_DATA.ELEMENT_ID LIKE 'TUHSED#178')
 ) as FF Where flagged is not null and TxTeam like '%' + @NAME + '%'
 )
  select * into #flag from cte_flag;


select *,

(SELECT   top 1     CASE WHEN LEN(CLARITY..ED_IEV_EVENT_INFO.EVENT_DISPLAY_NAME) > 2 THEN 1 ELSE 0 END AS TRA
FROM            CLARITY..ED_IEV_PAT_INFO LEFT OUTER JOIN
                         CLARITY..ED_IEV_EVENT_INFO ON CLARITY..ED_IEV_PAT_INFO.EVENT_ID = CLARITY..ED_IEV_EVENT_INFO.EVENT_ID
WHERE        (CLARITY..ED_IEV_EVENT_INFO.EVENT_DISPLAY_NAME LIKE 'Trauma Activat%') AND (CLARITY..ED_IEV_PAT_INFO.PAT_ENC_CSN_ID = CSNID)) as TRAEVENT


 from (
select DX_NAME,CSNID,CAT_NAME,ED2ICU,Age,MRN as Pat_ID,ED_Date,ESI,Adm_Cat,Site,ICU_UPGR_HRS,Expired,Diagnosis_Name, Reason,
DC_Diagnosis_list,TxTeamName,PAT_ENC_CSN_DI,TxTeam,Problem_List,Chief_Complaint,HospLOS,ED2ED,
case when REASON in('DC and Return Admit','Admitted after DC') then
(case when  REASON in('DC and Return Admit') and  TxTeam like '%' + @NAME + '%' then 1 else 0 end) else 1 end DCRttmMe,

case when Diagnosis_Name LIKE '%dissect%' OR
Diagnosis_Name LIKE '%meningitis%' OR
Diagnosis_Name LIKE '%pulmonary emboli%' OR
Diagnosis_Name LIKE '%appendicit%' OR
Diagnosis_Name LIKE '%pseudotumor%' OR
Diagnosis_Name LIKE '%spinal epidural%' OR
Diagnosis_Name LIKE '%perforated%' OR
(Diagnosis_Name LIKE '%myocard% infarction%' and Diagnosis_Name not  LIKE '%Rule%myocard%infarction%' and Diagnosis_Name not  LIKE '%old%myocard%infarction%') then
 'ED Dx' else 'New Dx' end EDDxTriggKnown,
Case when DC_Diagnosis_List LIKE '%dissect%' then 'dissection'
when DC_Diagnosis_List  LIKE '%cauda equin%' then 'cauda equina'
when DC_Diagnosis_List  LIKE '%meningitis%' then 'meningitis'
when DC_Diagnosis_List  LIKE '%necroti%fasc%' then 'nec fasc'
when DC_Diagnosis_List  LIKE '%subarach%hemorr%' then 'SAH'
when DC_Diagnosis_List LIKE '%pulmonary emboli%' then 'PE'
when DC_Diagnosis_List  LIKE '%appendicit%' then 'appendicitis'
when DC_Diagnosis_List  LIKE '%pseudotumor%' then 'pseudotumor'
when DC_Diagnosis_List  LIKE '%spinal epidural%' then 'SEA'
when DC_Diagnosis_List  LIKE '%perforated%' then 'perforation'
when DC_Diagnosis_List  LIKE '%myocard% infarction%' and DC_Diagnosis_List not  LIKE '%Rule%myocard%infarction%' and DC_Diagnosis_List
 not  LIKE '%old%myocard%infarction%' then 'MI' else 'Other' end as Dx_Criteria



from (
SELECT DX_NAME,CSNID, CAT_NAME, ED2ICU , case when FIRST_EMERGENCY_DEPARTMENT_ID = LAST_EMERGENCY_DEPARTMENT_ID then '1 ED' else '2 EDs' end as ED2ED,
pat.PAT_MRN_ID MRN,
 AGE_AT_ARRIVAL_YEARS as Age, ADT_ARRIVAL_DTTM as ED_Date, FED_3.ACUITY_LEVEL_C as ESI
    ,Case when FED_3.ED_DISPOSITION_C = '3' then 'Inpatient' when FED_3.ED_DISPOSITION_C = '10' then 'Obsv' when FED_3.ED_DISPOSITION_C = '99' then 'DC' else 'Other' End as Adm_Cat
 ,case when FIRST_EMERGENCY_DEPARTMENT_ID = '3050047' then 'TUH' WHEN  FIRST_EMERGENCY_DEPARTMENT_ID = '3050038' THEN 'EH'
  WHEN  FIRST_EMERGENCY_DEPARTMENT_ID = '3050218' THEN 'JH' Else 'Oth' END as Site,

Case when ED2ICU = 0 then '' else ED2ICU END as ICU_upgr_Hrs,
      Case when Cat_name like '%expired%' then 1 else 0 end as Expired,

  (SELECT        TOP (1) CLARITY..V_CUBE_D_DIAGNOSIS.DIAGNOSIS_NAME
  FROM           CLARITY..PAT_ENC_DX RIGHT OUTER JOIN
                         CLARITY..V_CUBE_D_DIAGNOSIS ON CLARITY..PAT_ENC_DX.DX_ID = CLARITY..V_CUBE_D_DIAGNOSIS.DIAGNOSIS_ID
WHERE        (CLARITY..PAT_ENC_DX.DX_ED_YN = 'Y') AND (CLARITY..PAT_ENC_DX.PAT_ENC_CSN_ID = CSNID) ) as DIAGNOSIS_NAME


,
CAT_NAME as Reason,


  (Select dx_name + ' - ' as 'data()'
from clarity..pat_enc_dx ped join clarity..clarity_EDG ce on ped.dx_id = ce.dx_id
where  ped.pat_enc_csn_id = csnid
for xml path('') ) as DC_Diagnosis_List,


REPLACE((SELECT Distinct TT_PROVIDER_ID + ', ' AS 'data()'
FROM [CLARITY..TRTTEAM_AUDIT] TT
  where TT.PAT_ENC_CSN_ID = CSNID and TT_ED_PROV_YN = 'Y'
FOR XML PATH('')
),'<','<') as TxTeamName,

CSNID as PAT_ENC_CSN_DI,
COALESCE((
SELECT STUFF(
  (SELECT ', ' + name
   FROM CLARITY..trtteam_audit tt
   INNER JOIN CLARITY..clarity_emp ce
   ON tt.tt_provider_id = ce.prov_id
   OR tt.tt_provider_id = ce.user_id
   WHERE tt.pat_enc_csn_id = csnid
   AND tt.tt_ed_prov_yn = 'y'
   GROUP BY name
   ORDER BY name
   FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 2, '')), '') AS txteam,

left((select stuff((select ', ' + ce.dx_name as 'data()'
from clarity..problem_list pl join clarity..clarity_edg ce on pl.dx_id = ce.dx_id where pl.pat_id = fed_3.pat_id
for xml path('')), 1, 2, '')),250)
as Problem_List,

 datediff(hh,PEHH.ED_DISP_TIME,PEHH.HOSP_DISCH_TIME) /24.0 as HospLOS,

 (SELECT        TOP (1) ISNULL(MAX(R1), '') + ', ' + ISNULL(MAX(R2), '') AS CC
                          FROM            (SELECT        CASE WHEN LINE = 1 THEN REASON_VISIT_NAME END AS R1, CASE WHEN LINE = 2 THEN REASON_VISIT_NAME END AS R2
                                                    FROM            CLARITY..PAT_ENC_RSN_VISIT INNER JOIN
                         CLARITY..CL_RSN_FOR_VISIT ON CLARITY..PAT_ENC_RSN_VISIT.ENC_REASON_ID = CLARITY..CL_RSN_FOR_VISIT.REASON_VISIT_ID

                                                    WHERE        (PAT_ENC_CSN_ID =CSNID) AND (LEN(REASON_VISIT_NAME) > 1)
                                                    GROUP BY CASE WHEN LINE = 1 THEN REASON_VISIT_NAME END, CASE WHEN LINE = 2 THEN REASON_VISIT_NAME END) AS TT) AS Chief_Complaint
FROM (
Select DX_NAME,CSNID, CAT_NAME, ED2ICU
FROM #dxteam TE_DX
Where
(DX_NAME NOT LIKE '%non%') AND
(DX_NAME NOT LIKE '%rule out%') AND
(DX_NAME NOT LIKE '%hx%') AND
(DX_NAME NOT LIKE '%type 2%') AND
(DX_NAME NOT LIKE '%follow%') AND
(DX_NAME NOT LIKE '%chronic%') AND
(DX_NAME NOT LIKE '%old%') AND
(DX_NAME NOT LIKE '%otitis%') AND
(DX_NAME NOT LIKE '%drum%') AND
(DX_NAME NOT LIKE '%septum%') AND
(DX_NAME NOT LIKE '%cornea%') AND
(DX_NAME NOT LIKE '%tympan%') AND
(DX_NAME NOT LIKE '%vaccin%') AND
(DX_NAME NOT LIKE '%history%')
GROUP BY  DX_NAME,CSNID, CAT_NAME, ED2ICU
UNION

Select DX_NAME,CSNID, CAT_NAME, ED2ICU
FROM #icu icu

UNION

Select DX_NAME,CSNID, CAT_NAME, ED2ICU
FROM #exp expp

UNION

Select DX_NAME,CSNID, CAT_NAME, ED2ICU
FROM #flag TE_FLAG
UNION

Select DX_NAME,CSNIDD as CSNID, CAT_NAMED as CAT_NAME, ED2ICU
FROM #readm READM

UNION

Select DX_NAME,CSNIDA as CSNID, CAT_NAMEA as CAT_NAME, ED2ICU
FROM #readm REff) as DDD
 JOIN CLARITY..F_ED_ENCOUNTERS AS FED_3 ON fed_3.PAT_ENC_CSN_ID = CSNID and fed_3.first_emergency_department_id in ('3050047','3050038', '3050218')
  JOIN CLARITY..PATIENT pat ON fed_3.pat_id = pat.pat_id
  JOIN CLARITY..PAT_enc_hsp pehh ON pehh.PAT_ENC_CSN_ID = CSNID
  ) FINN
where  case when REASON in('DC and Return Admit','Admitted after DC') then
(case when  REASON in('DC and Return Admit') and  TxTeam like '%' + @NAME + '%' then 1 else 0 end) else 1 end = 1 and
case when  REASON like 'Diagn%' and DC_Diagnosis_list like '%NSTEMI%' then 0 else 1 end = 1
) PPRR





GO


set nocount on;
set ANSI_WARNINGS OFF;
if object_id('tempdb..#inclusion') is not null
   drop table #inclusion;
with cte_Inclusion as (Select top 20
--distinct
 ped.pat_enc_csn_id csni,fed.pat_id pidi from  pat_enc_dx ped
join f_ed_encounters fed on fed.PAT_ENC_CSN_ID = ped.PAT_ENC_CSN_ID
join  clarity_edg ce on ce.dx_id = ped.dx_id AND

--(dx_name like '%fentan%' or  dx_name like '%opiat%'  or  dx_name like '%opiod%'
--or  dx_name like '%narcot%'  or  dx_name like '%heroin%')
--or
current_icd10_list in ('F11.90','F11.10','F11.11','F11.20','F11.99','F11.93')


 where
 fed.ed_disposition_c in (1,2,3,4,10,8) and fed.FIRST_EMERGENCY_DEPARTMENT_ID in ('3050038','3050047')
and adt_arrival_dttm between '2020-01-01 00:00:00.000' and '2023-01-01 00:00:00.000'

)
select * into #inclusion from cte_Inclusion;

select inc.*, datediff(mi,adt_arrival_dttm,TRIAGE_START_DTTM) ED_Arrival_Triage,
datediff(mi,adt_arrival_dttm,dee.PROV_ASSIGN_DTTM) ED_Arrival_Provider_Assigned,
 datediff(mi,adt_arrival_dttm,Coalesce(fed.ed_disposition_dttm,fed.ed_departure_dttm)) ED_Arrival_Disposition,

  REPLACE((SELECT  Med + ', ' AS 'data()'
 From (
SELECT Left(stuff(DESCRIPTION, patindex('%[0-9]%', DESCRIPTION), 1, ''),30) Med
  FROM [Clarity].[dbo].[ORDER_MED] orm
  --join clarity_medication cm on om.MEDICATION_ID = cm.MEDICATION_ID
  where (ORM.PAT_ENC_CSN_ID  = csni) AND (ORM.ORDER_CLASS_C IN(1)) AND (COALESCE(Order_inst,Update_date) < dateadd(hh,0,fed.ed_departure_dttm))
  group by Left(stuff(DESCRIPTION, patindex('%[0-9]%', DESCRIPTION), 1, ''),30)
  ) RT
  FOR XML PATH('')
),'<','<')  as EDMeds,

  coalesce( REPLACE((SELECT DX_name + ', ' AS 'data()'
 FROM            dbo.PAT_ENC_DX INNER JOIN
  dbo.PAT_ENC AS JJ ON dbo.PAT_ENC_DX.PAT_ENC_CSN_ID = JJ.PAT_ENC_CSN_ID INNER JOIN
dbo.CLARITY_EDG ON dbo.PAT_ENC_DX.DX_ID = dbo.CLARITY_EDG.DX_ID
WHERE        (JJ.PAT_ENC_CSN_ID = fed.pat_enc_Csn_id )
FOR XML PATH('')),'<','<') ,
     (Select DX_NAME + ' - ' as 'data()'
 from clarity_edg ce
  join HSP_ACCT_DX_LIST hsp_dx on ce.dx_id = hsp_dx.dx_id
  where  hsp_dx.HSP_ACCOUNT_ID = (select top 1 HSP_ACCOUNT_ID from
  HSP_ACCOUNT HSP_ACCOUNT where HSP_ACCOUNT.PRIM_ENC_CSN_ID = fed.pat_enc_Csn_id
    )
    for xml path('') )) DX_LIST_All,

(select DX_NAME + ', ' as 'data()'
from (select DX_NAME from CLARITY..MEDICAL_HX pl
INNER JOin CLARITY..CLARITY_EDG ce ON pl.DX_ID = ce.DX_ID
where pl.pat_id = pidi and DateDiff(d,pl.MED_HX_START_DT,fed.ed_departure_dttm)> 0) jj
group by DX_NAME
for xml path('')) as PMH,
(select ce.dx_name + ', ' as 'data()'
from
clarity..problem_list pl join clarity..clarity_edg ce on pl.dx_id = ce.dx_id where pl.pat_id = pidi
and datediff(d,pl.noted_date,fed.ED_DEPARTURE_DTTM)between '0' and '180'
for xml path('')) problem_list
,z_race.name as race,z_ethic.name as ethnicity,z_sex.name as gender,
  datediff(yy,birth_date,adt_arrival_dttm) as Age
 from #inclusion inc
join f_ed_encounters fed on fed.PAT_ENC_CSN_ID = csni
join dm_ed_enc dee on dee.pat_enc_Csn_id = fed.PAT_ENC_CSN_ID
left outer join patient pat on pidi = pat.pat_id
Left outer join PATIENT_RACE AS p_race  ON  p_race.PAT_ID = pat.PAT_ID

Left outer join ZC_PATIENT_RACE AS z_race ON z_race.PATIENT_RACE_C = p_race.PATIENT_RACE_C

Left outer join ZC_ETHNIC_GROUP AS z_ethic  ON z_ethic.ETHNIC_GROUP_C = pat.ETHNIC_GROUP_C

Left outer join ZC_SEX AS z_sex ON  z_sex.RCPT_MEM_SEX_C = pat.SEX_C
ere's an updated list of the information we'd like to obtain. Let us know which aspects might not be possible.

    Age
    Gender
    Race
    Time of arrival to Emergency Room triage
    Time of administration of oxycodone ER, oxycodone IR, or IV hydromorphone
    Time provider assigned
    Dosage and administration time of opiates (including oxycodone IR, oxycodone ER, hydromorphone, methadone, and buprenorphine) given during ED course (excluding boarding period).
    Benzodiazepine, if given.
        dosage
    Substance use
        Opioids [F11.90, F11.10, F11.11, F11.20, 11.99, F11.93]
        Fentanyl
        Alcohol [F10.10, F10.20, F10.221, F10.229]
        K2
        Methamphetamine [F19.20]
        Cocaine/Crack Cocaine [F14.10, F14.20]
        PCP [F16.20 (dependence on hallucinogen)]
        Xylazine (tranq)
    Emergency room discharge disposition
    Other comorbidities
        HIV status [B20, Z21]
        HCV status [B17.10, B18.2, B19.20, R76.8, Z86.19]
        Depression [F32.A, F06.31, F41.8, F32.3, F32.9]
        Anxiety [F41.9, F41.8, F41.0, F41.1, F41.8]
        Schizophrenia [F20.0, F20.1, F20.2, F20.3, F20.89, F20.9, F21, F23, F29]
        Prior history of leaving AMA [Z53.20, Z53.29]
        Homelessness [Z59.00, Z59.01, Z59.811, Z59.812, Z59.819, Z59.89, Z59.9]

warmly,
timothy garton

select * from order_med where pat_enc_Csn_id = 46903508


set nocount on;
set ANSI_WARNINGS OFF;
if object_id('tempdb..#inclusion') is not null
   drop table #inclusion;

select * from order_med where pat_enc_Csn_id = 46903508

with cte_Inclusion as (Select top 20
--distinct
 ped.pat_enc_csn_id csni,fed.pat_id pidi from  pat_enc_dx ped
join f_ed_encounters fed on fed.PAT_ENC_CSN_ID = ped.PAT_ENC_CSN_ID
join  clarity_edg ce on ce.dx_id = ped.dx_id AND

--(dx_name like '%fentan%' or  dx_name like '%opiat%'  or  dx_name like '%opiod%'
--or  dx_name like '%narcot%'  or  dx_name like '%heroin%')
--or
current_icd10_list in ('F11.90','F11.10','F11.11','F11.20','F11.99','F11.93')


 where
 fed.ed_disposition_c in (1,2,3,4,10,8) and fed.FIRST_EMERGENCY_DEPARTMENT_ID in ('3050038','3050047')
and adt_arrival_dttm between '2020-01-01 00:00:00.000' and '2023-01-01 00:00:00.000'

)
select * into #inclusion from cte_Inclusion;

select inc.*, datediff(mi,adt_arrival_dttm,TRIAGE_START_DTTM) ED_Arrival_Triage,
datediff(mi,adt_arrival_dttm,dee.PROV_ASSIGN_DTTM) ED_Arrival_Provider_Assigned,
 datediff(mi,adt_arrival_dttm,Coalesce(fed.ed_disposition_dttm,fed.ed_departure_dttm)) ED_Arrival_Disposition,

  REPLACE((SELECT  Med + ', ' AS 'data()'
 From (
SELECT Left(stuff(DESCRIPTION, patindex('%[0-9]%', DESCRIPTION), 1, ''),30) Med
  FROM [Clarity].[dbo].[ORDER_MED] orm
  --join clarity_medication cm on om.MEDICATION_ID = cm.MEDICATION_ID
  where (ORM.PAT_ENC_CSN_ID  = csni) AND orm.order_status_c in('5','10','11') and (ORM.ORDER_CLASS_C IN(1)) AND (COALESCE(Order_inst,Update_date) < dateadd(hh,0,fed.ed_departure_dttm))
  group by Left(stuff(DESCRIPTION, patindex('%[0-9]%', DESCRIPTION), 1, ''),30)
  ) RT
  FOR XML PATH('')
),'<','<')  as EDMeds,
(select top 1 display_name  from order_med om where om.PAT_ENC_CSN_ID = fed.pat_enc_Csn_id
--and om.ordering_mode = '2'
 and om.order_status_c in('5','10','11')
and  om.DISPLAY_NAME like '%oxycodone%' ) oxygiven,
 (select top 1 DISPLAY_NAME  from order_med om where om.PAT_ENC_CSN_ID = fed.pat_enc_Csn_id
--and om.ordering_mode = '2'
 and om.order_status_c in('5','10','11')
and  om.display_name like '%HYDROMORPHON%' ) dilaudidgiven,
 (select top 1 DISPLAY_NAME  from order_med om where om.PAT_ENC_CSN_ID = fed.pat_enc_Csn_id
--and om.ordering_mode = '2'
 and om.order_status_c in('5','10','11')
and  om.display_name like '%buprenorph%' ) bupgiven,
 (select top 1 DISPLAY_NAME
   from order_med om where om.PAT_ENC_CSN_ID = fed.pat_enc_Csn_id
--and om.ordering_mode = '2'
 and om.order_status_c in('5','10','11')
and  om.description like '%midazolam%' or om.description like '%lorazepam%' or om.description like '%zepam%') benzogiven,

  coalesce( REPLACE((SELECT DX_name + ', ' AS 'data()'
 FROM            dbo.PAT_ENC_DX INNER JOIN
  dbo.PAT_ENC AS JJ ON dbo.PAT_ENC_DX.PAT_ENC_CSN_ID = JJ.PAT_ENC_CSN_ID INNER JOIN
dbo.CLARITY_EDG ON dbo.PAT_ENC_DX.DX_ID = dbo.CLARITY_EDG.DX_ID
WHERE        (JJ.PAT_ENC_CSN_ID = fed.pat_enc_Csn_id )
FOR XML PATH('')),'<','<') ,
     (Select DX_NAME + ' - ' as 'data()'
 from clarity_edg ce
  join HSP_ACCT_DX_LIST hsp_dx on ce.dx_id = hsp_dx.dx_id
  where  hsp_dx.HSP_ACCOUNT_ID = (select top 1 HSP_ACCOUNT_ID from
  HSP_ACCOUNT HSP_ACCOUNT where HSP_ACCOUNT.PRIM_ENC_CSN_ID = fed.pat_enc_Csn_id
    )
    for xml path('') )) DX_LIST_All,

(select DX_NAME + ', ' as 'data()'
from (select DX_NAME from CLARITY..MEDICAL_HX pl
INNER JOin CLARITY..CLARITY_EDG ce ON pl.DX_ID = ce.DX_ID
where pl.pat_id = pidi and DateDiff(d,pl.MED_HX_START_DT,fed.ed_departure_dttm)> 0) jj
group by DX_NAME
for xml path('')) as PMH,
(select ce.dx_name + ', ' as 'data()'
from
clarity..problem_list pl join clarity..clarity_edg ce on pl.dx_id = ce.dx_id where pl.pat_id = pidi
and datediff(d,pl.noted_date,fed.ED_DEPARTURE_DTTM)between '0' and '180'
for xml path('')) problem_list,

  coalesce( REPLACE((SELECT Current_ICD10_list + ', ' AS 'data()'
 FROM            dbo.PAT_ENC_DX INNER JOIN
  dbo.PAT_ENC AS JJ ON dbo.PAT_ENC_DX.PAT_ENC_CSN_ID = JJ.PAT_ENC_CSN_ID INNER JOIN
dbo.CLARITY_EDG ON dbo.PAT_ENC_DX.DX_ID = dbo.CLARITY_EDG.DX_ID
WHERE        (JJ.PAT_ENC_CSN_ID = fed.pat_enc_Csn_id )
FOR XML PATH('')),'<','<') ,
     (Select current_ICD10_list + ' - ' as 'data()'
 from clarity_edg ce
  join HSP_ACCT_DX_LIST hsp_dx on ce.dx_id = hsp_dx.dx_id
  where  hsp_dx.HSP_ACCOUNT_ID = (select top 1 HSP_ACCOUNT_ID from
  HSP_ACCOUNT HSP_ACCOUNT where HSP_ACCOUNT.PRIM_ENC_CSN_ID = fed.pat_enc_Csn_id
    )
    for xml path('') )) DX_LIST_All_ICD,

(select DXi + ', ' as 'data()'
from (select CURRENT_ICD10_LIST dxi from CLARITY..MEDICAL_HX pl
INNER JOin CLARITY..CLARITY_EDG ce ON pl.DX_ID = ce.DX_ID
where pl.pat_id = pidi and DateDiff(d,pl.MED_HX_START_DT,fed.ed_departure_dttm)> 0) jj
group by dxi
for xml path('')) as PMH_ICD,
(select ce.CURRENT_ICD10_LIST + ', ' as 'data()'
from
clarity..problem_list pl join clarity..clarity_edg ce on pl.dx_id = ce.dx_id where pl.pat_id = pidi
and datediff(d,pl.noted_date,fed.ED_DEPARTURE_DTTM)between '0' and '180'
for xml path('')) problem_list_ICD


,z_race.name as race,z_ethic.name as ethnicity,z_sex.name as gender,
  datediff(yy,birth_date,adt_arrival_dttm) as Age
 from #inclusion inc
join f_ed_encounters fed on fed.PAT_ENC_CSN_ID = csni
join dm_ed_enc dee on dee.pat_enc_Csn_id = fed.PAT_ENC_CSN_ID
left outer join patient pat on pidi = pat.pat_id
Left outer join PATIENT_RACE AS p_race  ON  p_race.PAT_ID = pat.PAT_ID

Left outer join ZC_PATIENT_RACE AS z_race ON z_race.PATIENT_RACE_C = p_race.PATIENT_RACE_C

Left outer join ZC_ETHNIC_GROUP AS z_ethic  ON z_ethic.ETHNIC_GROUP_C = pat.ETHNIC_GROUP_C

Left outer join ZC_SEX AS z_sex ON  z_sex.RCPT_MEM_SEX_C = pat.SEX_C


set ANSI_WARNINGS OFF;
declare @startdt as datetime = dateadd(d,-22,getdate());
declare @enddt as datetime = getdate() ;
if object_id('tempdb..#oxydil') is not null
   drop table #oxydil;
   if object_id('tempdb..#main') is not null
   drop table #main;
with CTE_OxyDil as (
select fed.pat_enc_Csn_id csn, fed.pat_id pid, adt_arrival_dttm ArrTm,adt_arrival_dttm,
fed.ed_disposition_c,fed.ACUITY_LEVEL_C esi,peh.disch_disp_c hospdc,
case when fed.first_emergency_department_ID like '3050047' then 'TUH-ED' when
fed.first_emergency_department_ID like '3050038' then 'EH-ED' when
fed.first_emergency_department_ID like '3050047' then 'JH-ED' else 'oth' end as ED_Site,
case when fed.ED_DISPOSITION_C in('3','10') then 'adm' when fed.ED_DISPOSITION_C in('1')  then 'DC'
when fed.ED_DISPOSITION_C in('2') then 'transfer' when fed.ED_DISPOSITION_C in('4') then 'AMA'
when fed.ED_DISPOSITION_C in('8') then 'exp' else 'Oth' end Dispo
, fed.ED_DEPARTURE_DTTM deptm,[hosp_admsn_time] hatm1,coalesce(hosp_disch_time,getdate()) hdtm1   ,
(select top 1 display_name  from order_med om where om.PAT_ENC_CSN_ID = fed.pat_enc_Csn_id
--and om.ordering_mode = '2'
 and om.order_status_c in('5','10','11')
and  om.DISPLAY_NAME like '%oxycodone%' ) oxygiven,
 (select top 1 DISPLAY_NAME  from order_med om where om.PAT_ENC_CSN_ID = fed.pat_enc_Csn_id
--and om.ordering_mode = '2'
 and om.order_status_c in('5','10','11')
and  om.display_name like '%HYDROMORPHON%' ) dilaudidgiven,
 (select top 1 DISPLAY_NAME  from order_med om where om.PAT_ENC_CSN_ID = fed.pat_enc_Csn_id
--and om.ordering_mode = '2'
 and om.order_status_c in('5','10','11')
and  om.display_name like '%buprenorph%' ) bupgiven,


 (select department_name from  clarity_dep cd where cd.department_id = peh.department_id) dep1 ,

--datediff(d,HOSP_ADMSN_TIME,coalesce(peh.HOSP_DISCH_TIME,getdate())) LOSdays,
 (select top 1 zps.name from ZC_PAT_SERVICE ZPS where  peh.HOSP_SERV_C = zps.HOSP_SERV_C ) hosp_serv_nm

 from f_ed_encounters fed
 join pat_enc_hsp peh on peh.pat_enc_Csn_id = fed.pat_enc_csn_id

 join
((Select distinct ped.pat_enc_csn_id csnd from  pat_enc_dx ped
join  clarity_edg ce on ce.dx_id = ped.dx_id AND
ped.CONTACT_DATE between @startdt and @enddt and
(dx_name like '%fentan%' or  dx_name like '%opiat%'  or  dx_name like '%opiod%'
or dx_name like '%overdos%' or  dx_name like '%narcot%'  or  dx_name like '%heroin%')
or
current_icd10_list in ('T40.411A','T40.411D','T40.412A','T40.412D','T40.412S','T40.414A','T40.414D','T40.414S','T40.415A','T50.901A','T50.902A','T40.2X5A',
'T40.2X5D','T40.2X5S','T39.91XA','T39.92XA','T40.0X1A','T40.601A','T40.601D','T40.601S','T40.602A','T40.602D','T40.602S','T40.603A','T40.603D',
'T40.603S','T40.604A','T40.604D','T40.604S','T40.1','T40.1X','T40.1X1','T40.1X1A','T40.1X1D','T40.1X1S','T40.1X2','T40.1X2A','T40.1X2D',
'T40.1X2S','T40.1X4A','T40.1X4D','T40.1X4S','T40.1X5','T40.1X5A','T40.1X5D','T40.1X5S')
)) ff on fed.pat_enc_csn_id = ff.csnd


 where
 fed.ed_disposition_c in (2,3,4,10,8) and HOSP_DISCH_TIME is null
and coalesce(adt_arrival_dttm,HOSP_ADMSN_TIME) between @startdt and @enddt)

select * into #oxydil from CTE_OxyDil --where oxygiven is not null or dilaudidgiven is not null;
/*
with cte_ouddx as (select * from (select ped.pat_enc_csn_id csno,od.* ,
       ROW_NUMBER() OVER (PARTITION BY ped.pat_enc_csn_id ORDER BY dx_ID) RK
	   from pat_enc_dx ped join
#oxydil od on ped.pat_enc_csn_id = od.csn
join clarity_edg ce on ce.dx_id = ped.dx_id
where (dx_name like '%fentan%' or  dx_name like '%opiat%'  or  dx_name like '%opiod%'
or dx_name like '%overdos%' or  dx_name like '%narcot%'  or  dx_name like '%heroin%')
or
current_icd10_list in ('T40.411A','T40.411D','T40.412A','T40.412D','T40.412S','T40.414A','T40.414D','T40.414S','T40.415A','T50.901A','T50.902A','T40.2X5A',
'T40.2X5D','T40.2X5S','T39.91XA','T39.92XA','T40.0X1A','T40.601A','T40.601D','T40.601S','T40.602A','T40.602D','T40.602S','T40.603A','T40.603D',
'T40.603S','T40.604A','T40.604D','T40.604S','T40.1','T40.1X','T40.1X1','T40.1X1A','T40.1X1D','T40.1X1S','T40.1X2','T40.1X2A','T40.1X2D',
'T40.1X2S','T40.1X4A','T40.1X4D','T40.1X4S','T40.1X5','T40.1X5A','T40.1X5D','T40.1X5S')
) oud where rk = 1 )

select csno into #main from cte_ouddx odd;
*/
select *,(select 'DY-' + dyr + '--mme-' + mmm    + ', ' AS 'data()'
from (
select
cast(dayyr as varchar(10)) dyr, cast(mme as varchar(15)) mmm
 from (
select sum( omi.MORPHINE_EQUIV_MG_DOSE) mme,
datepart(dy,omi.TAKEN_TIME) dayyr from order_med om
join mar_admin_info omi on om.order_med_id = omi.order_med_id
where PAT_ENC_CSN_ID = csn and omi.MORPHINE_EQUIV_MG_DOSE is not null
group by datepart(dy,omi.TAKEN_TIME) ) MM
) sss  FOR XML PATH('')
) MMEperDay,

	    LOWER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
   (select top 1 note_text
  from hno_note_text
  where note_id in((select top 1  note_id
  from hno_info  where pat_enc_csn_id = csn and ip_note_type_c = '4'))
  order by LINE )  ,'|',''),';',' '), ' • ',''),'  ',' '),',',' ')) HNP_NoteLst,
  LOWER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
 (select top 1 note_text
  from hno_note_text
  where note_id in((select top 1  note_id
  from hno_info  where pat_enc_csn_id = csn and ip_note_type_c = '19'))
   order by LINE )  ,'|',''),';',' '), ' • ',''),'  ',' '),',',' ')) EDNoteFrst

 from (
Select *,
case when ppp.hospdc in('20','301','302','303','304','305','40','41','42') then 0 else 1 end as DeathEnc,
 select * from CLARITY_MEDICATION cm where  phARM_CLASS_C IN ( '130','1012','633') AS OPIATE_AGONIST

replace((select cme.Name  + '--' + ROUTE + '--' +  HV_Discrete_Dose + ', ' AS 'data()'  FROM ORDER_MED om
join CLARITY_MEDICATION cme on cme.MEDICATION_ID = om.MEDICATION_ID
   where [PAT_ENC_CSN_ID] = csn  and PHARM_SUBCLASS_C = '490'  and om.order_status_c in('5','10','11') and
    om.ordering_date between adt_arrival_dttm and dateadd(dd,20,adt_arrival_dttm)
   FOR XML PATH('') ),'/','-') Narcan,
   replace((select cme.Name  + '--' +  HV_Discrete_Dose + '--' +  ', ' AS 'data()'  FROM ORDER_MED om
join CLARITY_MEDICATION cme on cme.MEDICATION_ID = om.MEDICATION_ID
   where [PAT_ENC_CSN_ID] = csn and  om.DESCRIPTION like '%HYDROMORPHON%'  and om.order_status_c in('5','10','11') and
    om.ordering_date between adt_arrival_dttm and dateadd(dd,20,adt_arrival_dttm)
   FOR XML PATH('') ),'/','-') Dilaudid,
    replace((select cme.Name  + '--' +  HV_Discrete_Dose + '--' +   ', ' AS 'data()'  FROM ORDER_MED om
join CLARITY_MEDICATION cme on cme.MEDICATION_ID = om.MEDICATION_ID
   where [PAT_ENC_CSN_ID] = csn and  om.DESCRIPTION like '%oxycodon%'  and om.order_status_c in('5','10','11') and
    om.ordering_date between adt_arrival_dttm and dateadd(dd,20,adt_arrival_dttm)
   FOR XML PATH('') ),'/','-') Oxycodone,
       replace((select cme.Name  + '--' +  HV_Discrete_Dose + '--' +   ', ' AS 'data()'  FROM ORDER_MED om
join CLARITY_MEDICATION cme on cme.MEDICATION_ID = om.MEDICATION_ID
   where [PAT_ENC_CSN_ID] = csn and  om.DESCRIPTION like '%buprenorph%'  and om.order_status_c in('5','10','11') and
    om.ordering_date between adt_arrival_dttm and dateadd(dd,20,adt_arrival_dttm)
   FOR XML PATH('') ),'/','-') bupren
   --T0lerance

 from (

select * from (



select ma.*,
pat.pat_mrn_id MRN,--ma.hospdc hospdcc,
 (select CRV.REASON_VISIT_NAME DX_NAME from CL_RSN_FOR_VISIT CRV where crv.REASON_VISIT_ID = (
select top 1 ENC_REASON_ID from PAT_ENC_RSN_VISIT ped where csn = ped.pat_enc_csn_id)) CC,
   datediff(mi,adt_arrival_dttm,deptm) ED_LOS,
    datediff(dd,hatm1,coalesce(hdtm1,getdate())) Hosp_LOS,
 datediff(yy,birth_date,adt_arrival_dttm) as encage,

 (Select top 1 Name from   ZC_SEX zs where zs.INTERNAL_ID = (Select top 1 sex_c from Patient where patient.pat_id = pid)) gender,

(SELECT DX_NAME  + ', ' AS 'data()'   FROM            dbo.PAT_ENC_DX INNER JOIN
  dbo.PAT_ENC AS JJ ON dbo.PAT_ENC_DX.PAT_ENC_CSN_ID = JJ.PAT_ENC_CSN_ID INNER JOIN
dbo.CLARITY_EDG ON dbo.PAT_ENC_DX.DX_ID = dbo.CLARITY_EDG.DX_ID
WHERE        (JJ.PAT_ENC_CSN_ID = csn ) FOR XML PATH('')) as DX_name



 from #oxydil ma join patient pat on ma.pid = pat.pat_id
 ) LLL
  --where dx_name like '%fentan%' or  dx_name like '%opiat%'  or  dx_name like '%opiod%'
   --or dx_name like '%overdos%' or  dx_name like '%narcot%'  or  dx_name like '%heroin%'
) PPP
) SSS

set nocount on;
IF OBJECT_ID('TEMPDB..#main') IS NOT NULL
   DROP TABLE #main;
   IF OBJECT_ID('TEMPDB..#mocsn') IS NOT NULL
   DROP TABLE #mocsn;
   IF OBJECT_ID('TEMPDB..#LRR') IS NOT NULL
   DROP TABLE #LRR;

with CTE_MG as (
select pe.pat_id pidMG, pat_enc_Csn_id csn,contact_date, (pat.pat_mrn_id) MRN,pat.EMPR_ID_CMT employment,
(SELECT NAME from  dbo.ZC_DISP_ENC_TYPE zde where pe.ENC_TYPE_C = zde.DISP_ENC_TYPE_C) enctype,
datediff(yy,birth_date,contact_date) as encage,
BP_SYSTOLIC,	BP_DIASTOLIC,	pULSE heart_rate,	WEIGHT Clinic_Weight,	HEIGHT, BMI, BSA ,

(select zpr.name from ZC_PATIENT_RACE zpr where zpr.PATIENT_RACE_C =
(select top 1 PATIENT_RACE_C from PATIENT_RACE pr where pr.pat_id = pe.PAT_ID))as race,
(Select top 1 Name from   ZC_SEX zs where zs.INTERNAL_ID = (Select top 1 sex_c from Patient where patient.pat_id = pe.pat_id)) gender
from Pat_enc pe join patient pat on pat.pat_id = pe.pat_id
where department_id = '1000035' --'1000058'
and Enc_Type_C in('101','76','75','109','105','250','3','51','19','8')
and contact_date between'8/21/2022' and '8/31/2022'
)
select * into #main from (
select * ,
	 coalesce( REPLACE((SELECT CURRENT_ICD10_LIST + ', ' AS 'data()'
 FROM            dbo.PAT_ENC_DX INNER JOIN
  dbo.PAT_ENC AS JJ ON dbo.PAT_ENC_DX.PAT_ENC_CSN_ID = JJ.PAT_ENC_CSN_ID INNER JOIN
dbo.CLARITY_EDG ON dbo.PAT_ENC_DX.DX_ID = dbo.CLARITY_EDG.DX_ID
WHERE        (JJ.PAT_ENC_CSN_ID =  csn )
FOR XML PATH('')),'<','<') ,
     (Select CURRENT_ICD10_LIST + ' - ' as 'data()'
 from clarity_edg ce
  join HSP_ACCT_DX_LIST hsp_dx on ce.dx_id = hsp_dx.dx_id
  where  hsp_dx.HSP_ACCOUNT_ID = (select top 1 HSP_ACCOUNT_ID from
  HSP_ACCOUNT HSP_ACCOUNT where HSP_ACCOUNT.PRIM_ENC_CSN_ID =  csn

  )
    for xml path('') )) ICD

 from CTE_MG) GGG
 where ICD like '%E10%' or ICD like '%E11%' or ICD like '%I10%' or ICD like '%B16%' or ICD like '%B17%' or
 ICD like '%B18%' or ICD like '%B19%' or ICD like '%K74.6%' or ICD like '%I50%' or ICD like '%Z71.7%' or ICD like '%R80%'

 ;

with cte_csn as (select csn csnx
--, pidMG,ma.CONTACT_DATE
from #main ma join pat_enc pe on pe.PAT_ID = pidMg and
pe.CONTACT_DATE between dateadd(m,-6,ma.contact_date) and  dateadd(m,2,ma.contact_date)
)

select csnx into #mocsn from cte_csn ;


WITH cte_lrr AS (
    SELECT
        ores.pat_enc_csn_id AS csnop,ores.pat_id pido,
        --op.order_proc_id,
        cc.name,
        cc.component_id,
        ores.result_time,
        ores.ord_num_value AS result_num,
        ores.ord_value AS result_var,
        ROW_NUMBER() OVER (PARTITION BY ores.pat_enc_csn_id, ores.component_id ORDER BY ores.result_time) AS rk
    FROM #mocsn cov
    --JOIN clarity..order_proc op
    JOIN clarity..order_results ores ON ores.pat_enc_csn_id = cov.csnx
    JOIN clarity..clarity_component cc ON cc.component_id = ores.component_id
    JOIN clarity..pat_enc peh ON peh.pat_enc_csn_id = ores.pat_enc_csn_id
    WHERE ores.RESULT_DATE is not null
	--op.future_or_stand IS NULL --     AND op.instantiated_time IS NOT NULL
        --AND (op.order_status_c <> '4' OR op.order_status_c IS NULL)
),
cte_lrr_pivot AS (
    SELECT
        csnop,(select top 1 pat_id from pat_enc pe where pe.pat_enc_Csn_id = csnop) pidx,
  [96] as AFR_AMER_EGFR,
[1746] as AceRec2,
[84469] as AceBlockAb,
[100168] as AceRecAb,
[1510312] as CHOLESTEROL_TOTAL,
[1510387] as CRYSTALS,
[1510651] as GLOBULIN,
[1526068] as BLOOD_UREA_NITROGEN,
[1526212] as CO2,
[1526296] as CREATININE,
[1526664] as HEMOGLOBIN_A1C,
[1534071] as CREATININE_URINE,
[1534081] as POTASSIUM,
[1534098] as SODIUM,
[1534101] as CHLORIDE,
[1534435] as HEMOGLOBIN,
[1551409] as BLOOD_UA,
[1551411] as UROBILINOGEN_UA,
[1551412] as PROTEIN_UA,
[1551414] as LEUKOCYTE_ESTERASE_UA,
[1551415] as PH_UA,
[1552029] as RBC_UA,
[1552030] as WBC_UA,
[1553957] as URINE_PROTEIN_,
[1557711] as MICROALBUMIN_URINE,
[1557742] as MICROALBUMIN_CREATININE_RATIO,
[1557760] as CHOLESTEROL,
[1557763] as CHOLESTEROL_HDL_RATIO,
[1558175] as BUN,
[1726268] as HDL_CHOLESTEROL,
[1740200] as NON_AFR_AM_EGFR,
[1806667] as AceBlok2,
[1810043] as CREATININE_RANDOM_U,
[1810166] as CASTS,
[1810550] as PROTEIN_CREAT_RATIO,
[1810649] as PROTEIN_TOTAL,
[1810650] as ALBUMIN,
[1811467] as NON_HDL_CHOL__LDLVLDL,
[2000000] as AFR_AM_EGFR,
[2100137] as A1C,
[2100360] as BILIRUBIN_URINE,
[2100372] as CARBON_DIOXIDE,
[2100383] as CHOL_HDLC_RATIO,
[2100758] as TRIGLYCERIDES,
[10000036] as CREAT_GFR,
[10000120] as KETONEU,
[10000206] as TOT_PROT,
[10000211] as TRIG,
[10000242] as EST_GLOMERULAR_FILTRATION_RATE,
[11001494] as UREA_NITROGEN_BUN,
[11001543] as WHITE_BLOOD_CELLS


    FROM (
        SELECT csnop, component_id, result_var
        FROM cte_lrr
        WHERE rk = 1
    ) AS tab
    PIVOT (
        MAX(result_var) FOR component_id IN ([96],[1746],[84469],[100168],[1510312],[1510387],
[1510651],
[1526068],
[1526212],
[1526296],
[1526664],
[1534071],
[1534081],
[1534098],
[1534101],
[1534435],
[1551409],
[1551411],
[1551412],
[1551414],
[1551415],
[1552029],
[1552030],
[1553957],
[1557711],
[1557742],
[1557760],
[1557763],
[1558175],
[1726268],
[1740200],
[1806667],
[1810043],
[1810166],
[1810550],
[1810649],
[1810650],
[1811467],
[2000000],
[2100137],
[2100360],
[2100372],
[2100383],
[2100758],
[10000036],
[10000120],
[10000206],
[10000211],
[10000242],
[11001494],
[11001543]
        )
    ) AS pivot_table
)
SELECT * INTO #LRR
FROM cte_lrr_pivot;
--select * from #LRR

select * ,ROW_NUMBER() OVER (PARTITION BY pidmg ORDER BY contact_date desc) as RK,
(select top 1 order_inst from order_proc op where op.proc_id = '131' and op.PAT_ID = pidmg) Neph_ref_date,
(select top 1 description from order_med om where
om.pat_enc_csn_id = csn and ordering_mode_c = 1 -- and order_inst < contact_date
and om.MEDICATION_ID in ((select MEDICATION_ID from clarity..clarity_medication where pharm_class_c in('487','1061') group by MEDICATION_ID))
) ARB,
(select top 1 description from order_med om where
om.pat_enc_csn_id = csn and ordering_mode_c = 1 -- and order_inst < contact_date
and om.MEDICATION_ID in ((select MEDICATION_ID from clarity..clarity_medication where pharm_class_c in('9','1049') group by MEDICATION_ID))
) ACEi,
(select top 1 description from order_med om where
om.pat_enc_csn_id = csn and ordering_mode_c = 1 -- and order_inst < contact_date
and om.MEDICATION_ID in ((select MEDICATION_ID from clarity..clarity_medication where pharm_class_c in('1327','1280') group by MEDICATION_ID))
) SGLTi,
(select top 1 description from order_med om where
om.pat_enc_csn_id = csn and ordering_mode_c = 1 -- and order_inst < contact_date
and om.MEDICATION_ID in ((select MEDICATION_ID from clarity..clarity_medication where pharm_class_c in('919','1345') group by MEDICATION_ID))
) GLPi,



(select fhh.FH + ' - ' as 'data()'
from (SELECT (Select top 1 name from ZC_MEDICAL_HX zmh where zmh.MEDICAL_HX_C= fhx.MEDICAL_HX_C)
+ ':' +
(Select top 1 name from ZC_relation zcr where zcr.RELATION_C =  fhx.RELATION_C) FH
FROM FAMILY_HX fhx where PAT_ENC_CSN_ID = Csn  group by    [MEDICAL_HX_C]      ,[RELATION_C]
) fhh
for xml path('') ) FHX,
	 (SELECT        TOP (1) clarity..V_CUBE_D_PAYOR.Financial_Class
  FROM            clarity..PAT_ACCT_CVG INNER JOIN
  clarity..V_CUBE_D_PAYOR ON clarity..PAT_ACCT_CVG.PAYOR_ID = clarity..V_CUBE_D_PAYOR.PAYOR_ID
   WHERE        (clarity..PAT_ACCT_CVG.PAT_ID = PIDMG)
     ORDER BY clarity..PAT_ACCT_CVG.LINE DESC) AS INS,

 coalesce( REPLACE((SELECT DX_NAME + ', ' AS 'data()'
 FROM            dbo.PAT_ENC_DX INNER JOIN
  dbo.PAT_ENC AS JJ ON dbo.PAT_ENC_DX.PAT_ENC_CSN_ID = JJ.PAT_ENC_CSN_ID INNER JOIN
dbo.CLARITY_EDG ON dbo.PAT_ENC_DX.DX_ID = dbo.CLARITY_EDG.DX_ID
WHERE        (JJ.PAT_ENC_CSN_ID =  csn )
FOR XML PATH('')),'<','<') ,
     (Select dx_name + ' - ' as 'data()'
 from clarity_edg ce
  join HSP_ACCT_DX_LIST hsp_dx on ce.dx_id = hsp_dx.dx_id
  where  hsp_dx.HSP_ACCOUNT_ID = (select top 1 HSP_ACCOUNT_ID from
  HSP_ACCOUNT HSP_ACCOUNT where HSP_ACCOUNT.PRIM_ENC_CSN_ID =  csn

  )
    for xml path('') )) DX_LIST_All,
	 coalesce( REPLACE((SELECT CURRENT_ICD10_LIST + ', ' AS 'data()'
 FROM            dbo.PAT_ENC_DX INNER JOIN
  dbo.PAT_ENC AS JJ ON dbo.PAT_ENC_DX.PAT_ENC_CSN_ID = JJ.PAT_ENC_CSN_ID INNER JOIN
dbo.CLARITY_EDG ON dbo.PAT_ENC_DX.DX_ID = dbo.CLARITY_EDG.DX_ID
WHERE        (JJ.PAT_ENC_CSN_ID =  csn )
FOR XML PATH('')),'<','<') ,
     (Select CURRENT_ICD10_LIST + ' - ' as 'data()'
 from clarity_edg ce
  join HSP_ACCT_DX_LIST hsp_dx on ce.dx_id = hsp_dx.dx_id
  where  hsp_dx.HSP_ACCOUNT_ID = (select top 1 HSP_ACCOUNT_ID from
  HSP_ACCOUNT HSP_ACCOUNT where HSP_ACCOUNT.PRIM_ENC_CSN_ID =  csn

  )
    for xml path('') )) ICD_LIST_All
	from #main ma left outer join #LRR lrr on ma.pidMG = LRR.pidx


declare @startdt as datetime = '8/16/2016';
declare @enddt as datetime = '3/26/2023' ;
DROP TABLE IF EXISTS tempdb..#main;
DROP TABLE IF EXISTS tempdb..#main2;
DROP TABLE IF EXISTS tempdb..#pmh;


select * into #main2 from (
select fed.pat_enc_Csn_id csn2, fed.pat_id pid, adt_arrival_dttm,
fed.ed_disposition_c,fed.ACUITY_LEVEL_C esi,peh.disch_disp_c hospdc,pat_mrn_id mrn,
case when fed.first_emergency_department_ID like '3050047' then 'TUH-ED' when
fed.first_emergency_department_ID like '3050038' then 'EH-ED' when
fed.first_emergency_department_ID like '3050047' then 'JH-ED' else 'oth' end as ED_Site,
case when fed.ED_DISPOSITION_C in('3','10') then 'adm' when fed.ED_DISPOSITION_C in('1')  then 'DC'
when fed.ED_DISPOSITION_C in('2') then 'transfer' when fed.ED_DISPOSITION_C in('4') then 'AMA'
when fed.ED_DISPOSITION_C in('8') then 'exp' else 'Oth' end Dispo
, fed.ED_DEPARTURE_DTTM deptm,[hosp_admsn_time] hatm1,coalesce(hosp_disch_time,getdate()) hdtm1  ,
 (select top 1 zps.name from ZC_PAT_SERVICE ZPS where  peh.HOSP_SERV_C = zps.HOSP_SERV_C ) hosp_serv_nm,
    datediff(yy,birth_date,fed.adt_arrival_dttm) as encage,

 (Select top 1 Name from   ZC_SEX zs where zs.INTERNAL_ID = (Select top 1 sex_c from Patient where patient.pat_id = peh.pat_id)) gender,

(SELECT DX_NAME  + ', ' AS 'data()'   FROM            PAT_ENC_DX INNER JOIN
  PAT_ENC AS JJ ON PAT_ENC_DX.PAT_ENC_CSN_ID = JJ.PAT_ENC_CSN_ID INNER JOIN
CLARITY_EDG ON PAT_ENC_DX.DX_ID = CLARITY_EDG.DX_ID
WHERE        (JJ.PAT_ENC_CSN_ID = csn ) FOR XML PATH('')) as DX_name

(
SELECT comp_name + ': ' + ord_result + ', ' AS 'data()'   FROM
(
select orr.ORDER_PROC_ID, cast(ord_value as varchar(25)) ord_result,or0229r.component_ID,
(select external_name from  clarity_component cc where cc.component_id = orr.component_ID ) comp_name

  from ORDER_RESULTS orr where orr.ORDER_PROC_ID = opi) ff
   FOR XML PATH('')
   ) UDS_results

select fed.PAT_ID pid,fed.pat_enc_csn_id csnf,fed.ed_disposition_c,
fed.first_emergency_department_ID,fed.adt_arrival_dttm,fed.ed_disposition_dttm,fed.ed_departure_dttm,
(select top 1 order_proc_id from order_proc op where op.proc_id in ('64574','109153','207888')
and op.LAB_STATUS_C = '3' and op.ORDER_STATUS_C = '5'

) OPI,
(select CRV.REASON_VISIT_NAME DX_NAME from CL_RSN_FOR_VISIT CRV where crv.REASON_VISIT_ID in ('462','160088')

select top 1 ENC_REASON_ID from PAT_ENC_RSN_VISIT ped where fed.pat_enc_csn_id = ped.pat_enc_csn_id and ENC_REASON_ID in ('462','160088'))) XXCC,

REPLACE((SELECT DX_NAME + ', ' AS 'data()'
 FROM            dbo.PAT_ENC_DX INNER JOIN0229
  dbo.PAT_ENC AS JJ ON dbo.PAT_ENC_DX.PAT_ENC_CSN_ID = JJ.PAT_ENC_CSN_ID INNER JOIN
dbo.CLARITY_EDG ON dbo.PAT_ENC_DX.DX_ID = dbo.CLARITY_EDG.DX_ID
WHERE        (JJ.PAT_ENC_CSN_ID = fed.PAT_ENC_CSN_ID and DX_ED_YN is not null)
FOR XML PATH('')),'>',' ') as DXlist
from
f_ed_encounters fed join pat_enc_dx ped on fed.PAT_ENC_CSN_ID = ped.PAT_ENC_CSN_ID
where ped.dx_id in ((
select dx_id from clarity_edg ced where ced.CURRENT_ICD10_LIST like 'I46%'

))




USE [IP_REPORTING]
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


/**********************************************************************************************************************************************

*******************************************************************************************************************************************************/
ALTER PROCEDURE [dbo].[TSP_ASAP_ACGME_PROV_FOLLOWUPS]  @StartDt DATETIME,  @EndDt DATETIME
AS


if object_id('tempdb..#dxteam') is not null
drop table #dxteam;
   if object_id('tempdb..#icu') is not null
drop table #icu;
      if object_id('tempdb..#exp') is not null
drop table #exp;
      if object_id('tempdb..#readm') is not null
drop table #readm;
      if object_id('tempdb..#flag') is not null
drop table #flag;
      if object_id('tempdb..#sde') is not null
drop table #sde;

declare @NAME as varchar(100) = '%';
WITH CTE_EXP AS (
    SELECT CSNID, ED2ICU, CAT_NAME, DX_NAME, TxTeam
    FROM (
        SELECT
            PEH.PAT_ENC_CSN_ID AS CSNID,
            'Expired this Encounter' AS CAT_NAME,
            '0' AS ED2ICU,
            'QQ' AS DX_NAME,
            (
                SELECT COALESCE(
                    STUFF((
                        SELECT ', ' + name
                        FROM CLARITY..trtteam_audit ttt
                        INNER JOIN CLARITY..clarity_emp
                        ON ttt.tt_provider_id = CLARITY..clarity_emp.prov_id
                        OR ttt.tt_provider_id = CLARITY..clarity_emp.user_id
                        WHERE ttt.pat_enc_csn_id = PEH.PAT_ENC_CSN_ID
                        AND tt_ed_prov_yn = 'y'
                        ORDER BY name
                        FOR XML PATH('')
                    ), 1, 2, ''),
                    ''
                )
            ) AS TxTeam
        FROM CLARITY..PAT_ENC_HSP PEH
        JOIN CLARITY..F_ED_ENCOUNTERS AS F_ED_ENCOUNTERS_11
            ON PEH.PAT_ENC_CSN_ID = F_ED_ENCOUNTERS_11.PAT_ENC_CSN_ID
        WHERE (PEH.ADT_ARRIVAL_time BETWEEN @STARTDT AND @ENDDT)
            AND (PEH.disch_disp_c IN (20,301,302,303,304,305,40,41,42))
            AND (NOT (PEH.ED_DISPOSITION_C = '8'))
    ) AS FF
    WHERE TxTeam LIKE '%' + @NAME + '%'
)

select * into #exp from cte_exp;
WITH CTE_DX as (
SELECT CSNID,ED2ICU,CAT_NAME,'' as DX_NAME,TxTeam
From (
SELECT DISTINCT  PEH.PAT_ENC_CSN_ID as CSNID,
'Diagnosis based criteria' AS CAT_NAME ,'0' AS ED2ICU,

 COALESCE((
SELECT STRING_AGG(name, ', ') WITHIN GROUP (ORDER BY name)
FROM CLARITY..trtteam_audit
INNER JOIN CLARITY..clarity_emp
ON CLARITY..trtteam_audit.tt_provider_id = CLARITY..clarity_emp.prov_id
OR CLARITY..trtteam_audit.tt_provider_id = CLARITY..clarity_emp.user_id
WHERE CLARITY..trtteam_audit.pat_enc_csn_id = peh.pat_enc_csn_id
AND tt_ed_prov_yn = 'y'
), '') AS txteam


FROM    CLARITY..PAT_ENC_DX ped join CLARITY..CLARITY_EDG CE ON ped.DX_ID = CE.DX_ID INNER JOIN
        CLARITY..PAT_ENC_HSP AS PEH ON ped.PAT_ENC_CSN_ID = PEH.PAT_ENC_CSN_ID
WHERE  (peh.adt_arrival_time BETWEEN @StartDt AND @EndDt AND CE.CURRENT_ICD10_LIST IS NOT NULL)
AND (
(CE.CURRENT_ICD10_LIST IN ('G83.4', 'M72.6', 'I71.03', 'K35.32', 'K35.890', 'K35.33', 'K37', 'K35.80', 'K35.30', 'K36') OR
CE.CURRENT_ICD10_LIST LIKE 'K55.0%' OR
CE.CURRENT_ICD10_LIST LIKE 'K55.9%' OR
CE.CURRENT_ICD10_LIST LIKE 'I60%' OR
CE.DX_NAME LIKE '%dissect%' OR
CE.DX_NAME LIKE '%meningitis%' OR
CE.DX_NAME LIKE '%pulmonary emboli%' OR
CE.DX_NAME LIKE '%appendicit%' OR
CE.DX_NAME LIKE '%pseudotumor%' OR
CE.DX_NAME LIKE '%spinal epidural%' OR
CE.DX_NAME LIKE '%perforated%' OR
(CE.DX_NAME LIKE '%myocard% infarction%' and CE.DX_NAME not  LIKE '%Rule%myocard%infarction%' and CE.DX_NAME not  LIKE '%old%myocard%infarction%') )
) ) FFF  Where TxTeam like '%' + @NAME + '%'
)

select * into #dxteam from cte_Dx ;

with CTE_ICU as (
SELECT  CSNID,Min(EDICU) as ED2ICU,CAT_NAME,DX_NAME,TxTeam From (
SELECT        FED.PAT_ENC_CSN_ID as CSNID,DATEDIFF(hh,FED.ED_DEPARTURE_DTTM, ICUL.IN_DTTM) AS EDICU,'ICU Upgrade' AS CAT_NAME ,'QQ' as DX_NAME,
 COALESCE((
SELECT STRING_AGG(name, ', ') WITHIN GROUP (ORDER BY name)
FROM CLARITY..trtteam_audit
INNER JOIN CLARITY..clarity_emp
ON CLARITY..trtteam_audit.tt_provider_id = CLARITY..clarity_emp.prov_id
OR CLARITY..trtteam_audit.tt_provider_id = CLARITY..clarity_emp.user_id
WHERE CLARITY..trtteam_audit.pat_enc_csn_id = fed.pat_enc_csn_id
AND tt_ed_prov_yn = 'y'
), '') AS txteam

FROM CLARITY..F_PAT_ICU_LOCATION ICUL join CLARITY..F_ED_ENCOUNTERS FED ON ICUL.PAT_ENC_CSN_ID = FED.PAT_ENC_CSN_ID and fed.first_emergency_department_id in ('3050047','3050038', '3050218')
 WHERE (FED.ADT_ARRIVAL_DTTM BETWEEN @StartDt AND @EndDt) AND (FED.ED_DISPOSITION_C <> '8')
  AND (ICUL.DEPARTMENT_ID IN ('3050013', '3050045', '3050005', '3050014','3050020','3050016','3050008','200308', '3050002', '3050010', '3050222')
  ) AND
  (DATEDIFF(hh, FED.ED_DEPARTURE_DTTM,ICUL.IN_DTTM) BETWEEN '5' AND '168')) as FF  --7days
Where TxTeam like '%' + @NAME + '%'
 GROUP BY CSNID,CAT_NAME,DX_NAME,TxTeam
	 )
select * into #icu from cte_icu ;

With CTE_READM as (
SELECT CSNIDA,CSNIDD,ED2ICU,CAT_NAMEA,CAT_NAMED,DX_NAME,TxTeam From (
SELECT       F_ED_ENCOUNTERS_11.PAT_ENC_CSN_ID as CSNIDA, 'Admitted after DC' AS CAT_NAMEA ,
F_ED_ENCOUNTERS_11.PREV_HSP_PAT_ENC_CSN_ID as CSNIDD, 'DC and Return Admit' AS CAT_NAMED,
'0' AS ED2ICU,'QQ' as DX_NAME,

 COALESCE((
SELECT STRING_AGG(name, ', ') WITHIN GROUP (ORDER BY name)
FROM CLARITY..trtteam_audit
INNER JOIN CLARITY..clarity_emp
ON CLARITY..trtteam_audit.tt_provider_id = CLARITY..clarity_emp.prov_id
OR CLARITY..trtteam_audit.tt_provider_id = CLARITY..clarity_emp.user_id
WHERE CLARITY..trtteam_audit.pat_enc_csn_id = peh.pat_enc_csn_id
AND tt_ed_prov_yn = 'y'
), '') AS txteam

  FROM CLARITY..PAT_ENC_HSP peh INNER JOIN  CLARITY..F_ED_ENCOUNTERS AS F_ED_ENCOUNTERS_11 ON peh.PAT_ENC_CSN_ID = F_ED_ENCOUNTERS_11.PAT_ENC_CSN_ID AND F_ED_ENCOUNTERS_11.first_emergency_department_id in ('3050047','3050038', '3050218')
  Where (F_ED_ENCOUNTERS_11.ED_DISPOSITION_C In('3','10')) AND (ADT_ARRIVAL_DTTM BETWEEN @StartDt AND @EndDt)  AND
 (PREV_HSP_ENC_ED_YN = 'Y') AND (PREV_HSP_ENC_INPATIENT_YN = 'N') AND (PREV_HSP_ENC_HOURDIFF between 12 AND 168)
 ) as FF Where TxTeam like '%' + @NAME + '%' )

 select * into #readm from cte_readm;


with CTE_SDE as (
select hlv_id,element_id, cur_value_datetime ,contact_serial_num csnsd
FROM            CLARITY..SMRTDTA_ELEM_DATA  sed
Where    sed.ELEMENT_ID LIKE 'TUHSED#178'
)
select * into #sde from cte_sde;

with cte_flag as (
SELECT CSNID,ED2ICU,CAT_NAME,DX_NAME,TxTeam

 From ( SELECT FED_2.PAT_ENC_CSN_ID as CSNID,
 (Select top 1 csnsd from #sde csd where csd.csnsd = FED_2.PAT_ENC_CSN_ID) flagged,

 'Flagged_to_Follow_up' AS CAT_NAME ,'0' AS ED2ICU,'QQ' as DX_NAME,

            (
                SELECT COALESCE(
                    STUFF((
                        SELECT ', ' + name
                        FROM CLARITY..trtteam_audit ttt
                        INNER JOIN CLARITY..clarity_emp
                        ON ttt.tt_provider_id = CLARITY..clarity_emp.prov_id
                        OR ttt.tt_provider_id = CLARITY..clarity_emp.user_id
                        WHERE ttt.pat_enc_csn_id = fed_2.PAT_ENC_CSN_ID
                        AND tt_ed_prov_yn = 'y'
                        ORDER BY name
                        FOR XML PATH('')
                    ), 1, 2, ''),
                    ''
                )
            ) AS TxTeam

FROM   CLARITY..F_ED_ENCOUNTERS  FED_2

Where (FED_2.ED_DISPOSITION_C In('3','10')) AND (FED_2.ADT_ARRIVAL_DTTM BETWEEN @StartDt AND @EndDt) AND fed_2.first_emergency_department_id in ('3050047','3050038', '3050218')
--AND        (SMRTDTA_ELEM_DATA.CONTEXT_NAME LIKE 'ENCOUNTER') AND (SMRTDTA_ELEM_DATA.ELEMENT_ID LIKE 'TUHSED#178')
 ) as FF Where flagged is not null and TxTeam like '%' + @NAME + '%'
 )
  select * into #flag from cte_flag;


select *,

(SELECT   top 1     CASE WHEN LEN(CLARITY..ED_IEV_EVENT_INFO.EVENT_DISPLAY_NAME) > 2 THEN 1 ELSE 0 END AS TRA
FROM            CLARITY..ED_IEV_PAT_INFO LEFT OUTER JOIN
                         CLARITY..ED_IEV_EVENT_INFO ON CLARITY..ED_IEV_PAT_INFO.EVENT_ID = CLARITY..ED_IEV_EVENT_INFO.EVENT_ID
WHERE        (CLARITY..ED_IEV_EVENT_INFO.EVENT_DISPLAY_NAME LIKE 'Trauma Activat%') AND (CLARITY..ED_IEV_PAT_INFO.PAT_ENC_CSN_ID = CSNID)) as TRAEVENT


 from (
select DX_NAME,CSNID,CAT_NAME,ED2ICU,Age,MRN as Pat_ID,ED_Date,ESI,Adm_Cat,Site,ICU_UPGR_HRS,Expired,Diagnosis_Name, Reason,
DC_Diagnosis_list,TxTeamName,PAT_ENC_CSN_DI,TxTeam,Problem_List,Chief_Complaint,HospLOS,ED2ED,
case when REASON in('DC and Return Admit','Admitted after DC') then
(case when  REASON in('DC and Return Admit') and  TxTeam like '%' + @NAME + '%' then 1 else 0 end) else 1 end DCRttmMe,

case when Diagnosis_Name LIKE '%dissect%' OR
Diagnosis_Name LIKE '%meningitis%' OR
Diagnosis_Name LIKE '%pulmonary emboli%' OR
Diagnosis_Name LIKE '%appendicit%' OR
Diagnosis_Name LIKE '%pseudotumor%' OR
Diagnosis_Name LIKE '%spinal epidural%' OR
Diagnosis_Name LIKE '%perforated%' OR
(Diagnosis_Name LIKE '%myocard% infarction%' and Diagnosis_Name not  LIKE '%Rule%myocard%infarction%' and Diagnosis_Name not  LIKE '%old%myocard%infarction%') then
 'ED Dx' else 'New Dx' end EDDxTriggKnown,
Case when DC_Diagnosis_List LIKE '%dissect%' then 'dissection'
when DC_Diagnosis_List  LIKE '%cauda equin%' then 'cauda equina'
when DC_Diagnosis_List  LIKE '%meningitis%' then 'meningitis'
when DC_Diagnosis_List  LIKE '%necroti%fasc%' then 'nec fasc'
when DC_Diagnosis_List  LIKE '%subarach%hemorr%' then 'SAH'
when DC_Diagnosis_List LIKE '%pulmonary emboli%' then 'PE'
when DC_Diagnosis_List  LIKE '%appendicit%' then 'appendicitis'
when DC_Diagnosis_List  LIKE '%pseudotumor%' then 'pseudotumor'
when DC_Diagnosis_List  LIKE '%spinal epidural%' then 'SEA'
when DC_Diagnosis_List  LIKE '%perforated%' then 'perforation'
when DC_Diagnosis_List  LIKE '%myocard% infarction%' and DC_Diagnosis_List not  LIKE '%Rule%myocard%infarction%' and DC_Diagnosis_List
 not  LIKE '%old%myocard%infarction%' then 'MI' else 'Other' end as Dx_Criteria



from (
SELECT DX_NAME,CSNID, CAT_NAME, ED2ICU , case when FIRST_EMERGENCY_DEPARTMENT_ID = LAST_EMERGENCY_DEPARTMENT_ID then '1 ED' else '2 EDs' end as ED2ED,
pat.PAT_MRN_ID MRN,
 AGE_AT_ARRIVAL_YEARS as Age, ADT_ARRIVAL_DTTM as ED_Date, FED_3.ACUITY_LEVEL_C as ESI
    ,Case when FED_3.ED_DISPOSITION_C = '3' then 'Inpatient' when FED_3.ED_DISPOSITION_C = '10' then 'Obsv' when FED_3.ED_DISPOSITION_C = '99' then 'DC' else 'Other' End as Adm_Cat
 ,case when FIRST_EMERGENCY_DEPARTMENT_ID = '3050047' then 'TUH' WHEN  FIRST_EMERGENCY_DEPARTMENT_ID = '3050038' THEN 'EH'
  WHEN  FIRST_EMERGENCY_DEPARTMENT_ID = '3050218' THEN 'JH' Else 'Oth' END as Site,

Case when ED2ICU = 0 then '' else ED2ICU END as ICU_upgr_Hrs,
      Case when Cat_name like '%expired%' then 1 else 0 end as Expired,

  (SELECT        TOP (1) CLARITY..V_CUBE_D_DIAGNOSIS.DIAGNOSIS_NAME
  FROM           CLARITY..PAT_ENC_DX RIGHT OUTER JOIN
                         CLARITY..V_CUBE_D_DIAGNOSIS ON CLARITY..PAT_ENC_DX.DX_ID = CLARITY..V_CUBE_D_DIAGNOSIS.DIAGNOSIS_ID
WHERE        (CLARITY..PAT_ENC_DX.DX_ED_YN = 'Y') AND (CLARITY..PAT_ENC_DX.PAT_ENC_CSN_ID = CSNID) ) as DIAGNOSIS_NAME


,
CAT_NAME as Reason,


  (Select dx_name + ' - ' as 'data()'
from clarity..pat_enc_dx ped join clarity..clarity_EDG ce on ped.dx_id = ce.dx_id
where  ped.pat_enc_csn_id = csnid
for xml path('') ) as DC_Diagnosis_List,


REPLACE((SELECT Distinct TT_PROVIDER_ID + ', ' AS 'data()'
FROM [CLARITY..TRTTEAM_AUDIT] TT
  where TT.PAT_ENC_CSN_ID = CSNID and TT_ED_PROV_YN = 'Y'
FOR XML PATH('')
),'<','<') as TxTeamName,

CSNID as PAT_ENC_CSN_DI,
COALESCE((
SELECT STUFF(
  (SELECT ', ' + name
   FROM CLARITY..trtteam_audit tt
   INNER JOIN CLARITY..clarity_emp ce
   ON tt.tt_provider_id = ce.prov_id
   OR tt.tt_provider_id = ce.user_id
   WHERE tt.pat_enc_csn_id = csnid
   AND tt.tt_ed_prov_yn = 'y'
   GROUP BY name
   ORDER BY name
   FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 2, '')), '') AS txteam,

left((select stuff((select ', ' + ce.dx_name as 'data()'
from clarity..problem_list pl join clarity..clarity_edg ce on pl.dx_id = ce.dx_id where pl.pat_id = fed_3.pat_id
for xml path('')), 1, 2, '')),250)
as Problem_List,

 datediff(hh,PEHH.ED_DISP_TIME,PEHH.HOSP_DISCH_TIME) /24.0 as HospLOS,

 (SELECT        TOP (1) ISNULL(MAX(R1), '') + ', ' + ISNULL(MAX(R2), '') AS CC
                          FROM            (SELECT        CASE WHEN LINE = 1 THEN REASON_VISIT_NAME END AS R1, CASE WHEN LINE = 2 THEN REASON_VISIT_NAME END AS R2
                                                    FROM            CLARITY..PAT_ENC_RSN_VISIT INNER JOIN
                         CLARITY..CL_RSN_FOR_VISIT ON CLARITY..PAT_ENC_RSN_VISIT.ENC_REASON_ID = CLARITY..CL_RSN_FOR_VISIT.REASON_VISIT_ID

                                                    WHERE        (PAT_ENC_CSN_ID =CSNID) AND (LEN(REASON_VISIT_NAME) > 1)
                                                    GROUP BY CASE WHEN LINE = 1 THEN REASON_VISIT_NAME END, CASE WHEN LINE = 2 THEN REASON_VISIT_NAME END) AS TT) AS Chief_Complaint
FROM (
Select DX_NAME,CSNID, CAT_NAME, ED2ICU
FROM #dxteam TE_DX
Where
(DX_NAME NOT LIKE '%non%') AND
(DX_NAME NOT LIKE '%rule out%') AND
(DX_NAME NOT LIKE '%hx%') AND
(DX_NAME NOT LIKE '%type 2%') AND
(DX_NAME NOT LIKE '%follow%') AND
(DX_NAME NOT LIKE '%chronic%') AND
(DX_NAME NOT LIKE '%old%') AND
(DX_NAME NOT LIKE '%otitis%') AND
(DX_NAME NOT LIKE '%drum%') AND
(DX_NAME NOT LIKE '%septum%') AND
(DX_NAME NOT LIKE '%cornea%') AND
(DX_NAME NOT LIKE '%tympan%') AND
(DX_NAME NOT LIKE '%vaccin%') AND
(DX_NAME NOT LIKE '%history%')
GROUP BY  DX_NAME,CSNID, CAT_NAME, ED2ICU
UNION

Select DX_NAME,CSNID, CAT_NAME, ED2ICU
FROM #icu icu

UNION

Select DX_NAME,CSNID, CAT_NAME, ED2ICU
FROM #exp expp

UNION

Select DX_NAME,CSNID, CAT_NAME, ED2ICU
FROM #flag TE_FLAG
UNION

Select DX_NAME,CSNIDD as CSNID, CAT_NAMED as CAT_NAME, ED2ICU
FROM #readm READM

UNION

Select DX_NAME,CSNIDA as CSNID, CAT_NAMEA as CAT_NAME, ED2ICU
FROM #readm REff) as DDD
 JOIN CLARITY..F_ED_ENCOUNTERS AS FED_3 ON fed_3.PAT_ENC_CSN_ID = CSNID and fed_3.first_emergency_department_id in ('3050047','3050038', '3050218')
  JOIN CLARITY..PATIENT pat ON fed_3.pat_id = pat.pat_id
  JOIN CLARITY..PAT_enc_hsp pehh ON pehh.PAT_ENC_CSN_ID = CSNID
  ) FINN
where  case when REASON in('DC and Return Admit','Admitted after DC') then
(case when  REASON in('DC and Return Admit') and  TxTeam like '%' + @NAME + '%' then 1 else 0 end) else 1 end = 1 and
case when  REASON like 'Diagn%' and DC_Diagnosis_list like '%NSTEMI%' then 0 else 1 end = 1
) PPRR





GO


set nocount on;
set ANSI_WARNINGS OFF;
if object_id('tempdb..#inclusion') is not null
   drop table #inclusion;
with cte_Inclusion as (Select top 20
--distinct
 ped.pat_enc_csn_id csni,fed.pat_id pidi from  pat_enc_dx ped
join f_ed_encounters fed on fed.PAT_ENC_CSN_ID = ped.PAT_ENC_CSN_ID
join  clarity_edg ce on ce.dx_id = ped.dx_id AND

--(dx_name like '%fentan%' or  dx_name like '%opiat%'  or  dx_name like '%opiod%'
--or  dx_name like '%narcot%'  or  dx_name like '%heroin%')
--or
current_icd10_list in ('F11.90','F11.10','F11.11','F11.20','F11.99','F11.93')


 where
 fed.ed_disposition_c in (1,2,3,4,10,8) and fed.FIRST_EMERGENCY_DEPARTMENT_ID in ('3050038','3050047')
and adt_arrival_dttm between '2020-01-01 00:00:00.000' and '2023-01-01 00:00:00.000'

)
select * into #inclusion from cte_Inclusion;

select inc.*, datediff(mi,adt_arrival_dttm,TRIAGE_START_DTTM) ED_Arrival_Triage,
datediff(mi,adt_arrival_dttm,dee.PROV_ASSIGN_DTTM) ED_Arrival_Provider_Assigned,
 datediff(mi,adt_arrival_dttm,Coalesce(fed.ed_disposition_dttm,fed.ed_departure_dttm)) ED_Arrival_Disposition,

  REPLACE((SELECT  Med + ', ' AS 'data()'
 From (
SELECT Left(stuff(DESCRIPTION, patindex('%[0-9]%', DESCRIPTION), 1, ''),30) Med
  FROM [Clarity].[dbo].[ORDER_MED] orm
  --join clarity_medication cm on om.MEDICATION_ID = cm.MEDICATION_ID
  where (ORM.PAT_ENC_CSN_ID  = csni) AND (ORM.ORDER_CLASS_C IN(1)) AND (COALESCE(Order_inst,Update_date) < dateadd(hh,0,fed.ed_departure_dttm))
  group by Left(stuff(DESCRIPTION, patindex('%[0-9]%', DESCRIPTION), 1, ''),30)
  ) RT
  FOR XML PATH('')
),'<','<')  as EDMeds,

  coalesce( REPLACE((SELECT DX_name + ', ' AS 'data()'
 FROM            dbo.PAT_ENC_DX INNER JOIN
  dbo.PAT_ENC AS JJ ON dbo.PAT_ENC_DX.PAT_ENC_CSN_ID = JJ.PAT_ENC_CSN_ID INNER JOIN
dbo.CLARITY_EDG ON dbo.PAT_ENC_DX.DX_ID = dbo.CLARITY_EDG.DX_ID
WHERE        (JJ.PAT_ENC_CSN_ID = fed.pat_enc_Csn_id )
FOR XML PATH('')),'<','<') ,
     (Select DX_NAME + ' - ' as 'data()'
 from clarity_edg ce
  join HSP_ACCT_DX_LIST hsp_dx on ce.dx_id = hsp_dx.dx_id
  where  hsp_dx.HSP_ACCOUNT_ID = (select top 1 HSP_ACCOUNT_ID from
  HSP_ACCOUNT HSP_ACCOUNT where HSP_ACCOUNT.PRIM_ENC_CSN_ID = fed.pat_enc_Csn_id
    )
    for xml path('') )) DX_LIST_All,

(select DX_NAME + ', ' as 'data()'
from (select DX_NAME from CLARITY..MEDICAL_HX pl
INNER JOin CLARITY..CLARITY_EDG ce ON pl.DX_ID = ce.DX_ID
where pl.pat_id = pidi and DateDiff(d,pl.MED_HX_START_DT,fed.ed_departure_dttm)> 0) jj
group by DX_NAME
for xml path('')) as PMH,
(select ce.dx_name + ', ' as 'data()'
from
clarity..problem_list pl join clarity..clarity_edg ce on pl.dx_id = ce.dx_id where pl.pat_id = pidi
and datediff(d,pl.noted_date,fed.ED_DEPARTURE_DTTM)between '0' and '180'
for xml path('')) problem_list
,z_race.name as race,z_ethic.name as ethnicity,z_sex.name as gender,
  datediff(yy,birth_date,adt_arrival_dttm) as Age
 from #inclusion inc
join f_ed_encounters fed on fed.PAT_ENC_CSN_ID = csni
join dm_ed_enc dee on dee.pat_enc_Csn_id = fed.PAT_ENC_CSN_ID
left outer join patient pat on pidi = pat.pat_id
Left outer join PATIENT_RACE AS p_race  ON  p_race.PAT_ID = pat.PAT_ID

Left outer join ZC_PATIENT_RACE AS z_race ON z_race.PATIENT_RACE_C = p_race.PATIENT_RACE_C

Left outer join ZC_ETHNIC_GROUP AS z_ethic  ON z_ethic.ETHNIC_GROUP_C = pat.ETHNIC_GROUP_C

Left outer join ZC_SEX AS z_sex ON  z_sex.RCPT_MEM_SEX_C = pat.SEX_C


select * from order_med where pat_enc_Csn_id = 46903508


set nocount on;
set ANSI_WARNINGS OFF;
if object_id('tempdb..#inclusion') is not null
   drop table #inclusion;

select * from order_med where pat_enc_Csn_id = 46903508

with cte_Inclusion as (Select top 20
--distinct
 ped.pat_enc_csn_id csni,fed.pat_id pidi from  pat_enc_dx ped
join f_ed_encounters fed on fed.PAT_ENC_CSN_ID = ped.PAT_ENC_CSN_ID
join  clarity_edg ce on ce.dx_id = ped.dx_id AND

--(dx_name like '%fentan%' or  dx_name like '%opiat%'  or  dx_name like '%opiod%'
--or  dx_name like '%narcot%'  or  dx_name like '%heroin%')
--or
current_icd10_list in ('F11.90','F11.10','F11.11','F11.20','F11.99','F11.93')


 where
 fed.ed_disposition_c in (1,2,3,4,10,8) and fed.FIRST_EMERGENCY_DEPARTMENT_ID in ('3050038','3050047')
and adt_arrival_dttm between '2020-01-01 00:00:00.000' and '2023-01-01 00:00:00.000'

)
select * into #inclusion from cte_Inclusion;

select inc.*, datediff(mi,adt_arrival_dttm,TRIAGE_START_DTTM) ED_Arrival_Triage,
datediff(mi,adt_arrival_dttm,dee.PROV_ASSIGN_DTTM) ED_Arrival_Provider_Assigned,
 datediff(mi,adt_arrival_dttm,Coalesce(fed.ed_disposition_dttm,fed.ed_departure_dttm)) ED_Arrival_Disposition,

  REPLACE((SELECT  Med + ', ' AS 'data()'
 From (
SELECT Left(stuff(DESCRIPTION, patindex('%[0-9]%', DESCRIPTION), 1, ''),30) Med
  FROM [Clarity].[dbo].[ORDER_MED] orm
  --join clarity_medication cm on om.MEDICATION_ID = cm.MEDICATION_ID
  where (ORM.PAT_ENC_CSN_ID  = csni) AND orm.order_status_c in('5','10','11') and (ORM.ORDER_CLASS_C IN(1)) AND (COALESCE(Order_inst,Update_date) < dateadd(hh,0,fed.ed_departure_dttm))
  group by Left(stuff(DESCRIPTION, patindex('%[0-9]%', DESCRIPTION), 1, ''),30)
  ) RT
  FOR XML PATH('')
),'<','<')  as EDMeds,
(select top 1 display_name  from order_med om where om.PAT_ENC_CSN_ID = fed.pat_enc_Csn_id
--and om.ordering_mode = '2'
 and om.order_status_c in('5','10','11')
and  om.DISPLAY_NAME like '%oxycodone%' ) oxygiven,
 (select top 1 DISPLAY_NAME  from order_med om where om.PAT_ENC_CSN_ID = fed.pat_enc_Csn_id
--and om.ordering_mode = '2'
 and om.order_status_c in('5','10','11')
and  om.display_name like '%HYDROMORPHON%' ) dilaudidgiven,
 (select top 1 DISPLAY_NAME  from order_med om where om.PAT_ENC_CSN_ID = fed.pat_enc_Csn_id
--and om.ordering_mode = '2'
 and om.order_status_c in('5','10','11')
and  om.display_name like '%buprenorph%' ) bupgiven,
 (select top 1 DISPLAY_NAME
   from order_med om where om.PAT_ENC_CSN_ID = fed.pat_enc_Csn_id
--and om.ordering_mode = '2'
 and om.order_status_c in('5','10','11')
and  om.description like '%midazolam%' or om.description like '%lorazepam%' or om.description like '%zepam%') benzogiven,

  coalesce( REPLACE((SELECT DX_name + ', ' AS 'data()'
 FROM            dbo.PAT_ENC_DX INNER JOIN
  dbo.PAT_ENC AS JJ ON dbo.PAT_ENC_DX.PAT_ENC_CSN_ID = JJ.PAT_ENC_CSN_ID INNER JOIN
dbo.CLARITY_EDG ON dbo.PAT_ENC_DX.DX_ID = dbo.CLARITY_EDG.DX_ID
WHERE        (JJ.PAT_ENC_CSN_ID = fed.pat_enc_Csn_id )
FOR XML PATH('')),'<','<') ,
     (Select DX_NAME + ' - ' as 'data()'
 from clarity_edg ce
  join HSP_ACCT_DX_LIST hsp_dx on ce.dx_id = hsp_dx.dx_id
  where  hsp_dx.HSP_ACCOUNT_ID = (select top 1 HSP_ACCOUNT_ID from
  HSP_ACCOUNT HSP_ACCOUNT where HSP_ACCOUNT.PRIM_ENC_CSN_ID = fed.pat_enc_Csn_id
    )
    for xml path('') )) DX_LIST_All,

(select DX_NAME + ', ' as 'data()'
from (select DX_NAME from CLARITY..MEDICAL_HX pl
INNER JOin CLARITY..CLARITY_EDG ce ON pl.DX_ID = ce.DX_ID
where pl.pat_id = pidi and DateDiff(d,pl.MED_HX_START_DT,fed.ed_departure_dttm)> 0) jj
group by DX_NAME
for xml path('')) as PMH,
(select ce.dx_name + ', ' as 'data()'
from
clarity..problem_list pl join clarity..clarity_edg ce on pl.dx_id = ce.dx_id where pl.pat_id = pidi
and datediff(d,pl.noted_date,fed.ED_DEPARTURE_DTTM)between '0' and '180'
for xml path('')) problem_list,

  coalesce( REPLACE((SELECT Current_ICD10_list + ', ' AS 'data()'
 FROM            dbo.PAT_ENC_DX INNER JOIN
  dbo.PAT_ENC AS JJ ON dbo.PAT_ENC_DX.PAT_ENC_CSN_ID = JJ.PAT_ENC_CSN_ID INNER JOIN
dbo.CLARITY_EDG ON dbo.PAT_ENC_DX.DX_ID = dbo.CLARITY_EDG.DX_ID
WHERE        (JJ.PAT_ENC_CSN_ID = fed.pat_enc_Csn_id )
FOR XML PATH('')),'<','<') ,
     (Select current_ICD10_list + ' - ' as 'data()'
 from clarity_edg ce
  join HSP_ACCT_DX_LIST hsp_dx on ce.dx_id = hsp_dx.dx_id
  where  hsp_dx.HSP_ACCOUNT_ID = (select top 1 HSP_ACCOUNT_ID from
  HSP_ACCOUNT HSP_ACCOUNT where HSP_ACCOUNT.PRIM_ENC_CSN_ID = fed.pat_enc_Csn_id
    )
    for xml path('') )) DX_LIST_All_ICD,

(select DXi + ', ' as 'data()'
from (select CURRENT_ICD10_LIST dxi from CLARITY..MEDICAL_HX pl
INNER JOin CLARITY..CLARITY_EDG ce ON pl.DX_ID = ce.DX_ID
where pl.pat_id = pidi and DateDiff(d,pl.MED_HX_START_DT,fed.ed_departure_dttm)> 0) jj
group by dxi
for xml path('')) as PMH_ICD,
(select ce.CURRENT_ICD10_LIST + ', ' as 'data()'
from
clarity..problem_list pl join clarity..clarity_edg ce on pl.dx_id = ce.dx_id where pl.pat_id = pidi
and datediff(d,pl.noted_date,fed.ED_DEPARTURE_DTTM)between '0' and '180'
for xml path('')) problem_list_ICD


,z_race.name as race,z_ethic.name as ethnicity,z_sex.name as gender,
  datediff(yy,birth_date,adt_arrival_dttm) as Age
 from #inclusion inc
join f_ed_encounters fed on fed.PAT_ENC_CSN_ID = csni
join dm_ed_enc dee on dee.pat_enc_Csn_id = fed.PAT_ENC_CSN_ID
left outer join patient pat on pidi = pat.pat_id
Left outer join PATIENT_RACE AS p_race  ON  p_race.PAT_ID = pat.PAT_ID

Left outer join ZC_PATIENT_RACE AS z_race ON z_race.PATIENT_RACE_C = p_race.PATIENT_RACE_C

Left outer join ZC_ETHNIC_GROUP AS z_ethic  ON z_ethic.ETHNIC_GROUP_C = pat.ETHNIC_GROUP_C

Left outer join ZC_SEX AS z_sex ON  z_sex.RCPT_MEM_SEX_C = pat.SEX_C




set nocount on;
set ANSI_WARNINGS OFF;
declare @startdt as datetime = dateadd(d,-22,getdate());
declare @enddt as datetime = getdate() ;
if object_id('tempdb..#oxydil') is not null
   drop table #oxydil;
   if object_id('tempdb..#main') is not null
   drop table #main;
with CTE_OxyDil as (
select fed.pat_enc_Csn_id csn, fed.pat_id pid, adt_arrival_dttm ArrTm,adt_arrival_dttm,
fed.ed_disposition_c,fed.ACUITY_LEVEL_C esi,peh.disch_disp_c hospdc,
case when fed.first_emergency_department_ID like '3050047' then 'TUH-ED' when
fed.first_emergency_department_ID like '3050038' then 'EH-ED' when
fed.first_emergency_department_ID like '3050047' then 'JH-ED' else 'oth' end as ED_Site,
case when fed.ED_DISPOSITION_C in('3','10') then 'adm' when fed.ED_DISPOSITION_C in('1')  then 'DC'
when fed.ED_DISPOSITION_C in('2') then 'transfer' when fed.ED_DISPOSITION_C in('4') then 'AMA'
when fed.ED_DISPOSITION_C in('8') then 'exp' else 'Oth' end Dispo
, fed.ED_DEPARTURE_DTTM deptm,[hosp_admsn_time] hatm1,coalesce(hosp_disch_time,getdate()) hdtm1   ,
(select top 1 display_name  from order_med om where om.PAT_ENC_CSN_ID = fed.pat_enc_Csn_id
--and om.ordering_mode = '2'
 and om.order_status_c in('5','10','11')
and  om.DISPLAY_NAME like '%oxycodone%' ) oxygiven,
 (select top 1 DISPLAY_NAME  from order_med om where om.PAT_ENC_CSN_ID = fed.pat_enc_Csn_id
--and om.ordering_mode = '2'
 and om.order_status_c in('5','10','11')
and  om.display_name like '%HYDROMORPHON%' ) dilaudidgiven,
 (select top 1 DISPLAY_NAME  from order_med om where om.PAT_ENC_CSN_ID = fed.pat_enc_Csn_id
--and om.ordering_mode = '2'
 and om.order_status_c in('5','10','11')
and  om.display_name like '%buprenorph%' ) bupgiven,


 (select department_name from  clarity_dep cd where cd.department_id = peh.department_id) dep1 ,

--datediff(d,HOSP_ADMSN_TIME,coalesce(peh.HOSP_DISCH_TIME,getdate())) LOSdays,
 (select top 1 zps.name from ZC_PAT_SERVICE ZPS where  peh.HOSP_SERV_C = zps.HOSP_SERV_C ) hosp_serv_nm

 from f_ed_encounters fed
 join pat_enc_hsp peh on peh.pat_enc_Csn_id = fed.pat_enc_csn_id

 join
((Select distinct ped.pat_enc_csn_id csnd from  pat_enc_dx ped
join  clarity_edg ce on ce.dx_id = ped.dx_id AND
ped.CONTACT_DATE between @startdt and @enddt and
(dx_name like '%fentan%' or  dx_name like '%opiat%'  or  dx_name like '%opiod%'
or dx_name like '%overdos%' or  dx_name like '%narcot%'  or  dx_name like '%heroin%')
or
current_icd10_list in ('T40.411A','T40.411D','T40.412A','T40.412D','T40.412S','T40.414A','T40.414D','T40.414S','T40.415A','T50.901A','T50.902A','T40.2X5A',
'T40.2X5D','T40.2X5S','T39.91XA','T39.92XA','T40.0X1A','T40.601A','T40.601D','T40.601S','T40.602A','T40.602D','T40.602S','T40.603A','T40.603D',
'T40.603S','T40.604A','T40.604D','T40.604S','T40.1','T40.1X','T40.1X1','T40.1X1A','T40.1X1D','T40.1X1S','T40.1X2','T40.1X2A','T40.1X2D',
'T40.1X2S','T40.1X4A','T40.1X4D','T40.1X4S','T40.1X5','T40.1X5A','T40.1X5D','T40.1X5S')
)) ff on fed.pat_enc_csn_id = ff.csnd


 where
 fed.ed_disposition_c in (2,3,4,10,8) and HOSP_DISCH_TIME is null
and coalesce(adt_arrival_dttm,HOSP_ADMSN_TIME) between @startdt and @enddt)

select * into #oxydil from CTE_OxyDil --where oxygiven is not null or dilaudidgiven is not null;
/*
with cte_ouddx as (select * from (select ped.pat_enc_csn_id csno,od.* ,
       ROW_NUMBER() OVER (PARTITION BY ped.pat_enc_csn_id ORDER BY dx_ID) RK
	   from pat_enc_dx ped join
#oxydil od on ped.pat_enc_csn_id = od.csn
join clarity_edg ce on ce.dx_id = ped.dx_id
where (dx_name like '%fentan%' or  dx_name like '%opiat%'  or  dx_name like '%opiod%'
or dx_name like '%overdos%' or  dx_name like '%narcot%'  or  dx_name like '%heroin%')
or
current_icd10_list in ('T40.411A','T40.411D','T40.412A','T40.412D','T40.412S','T40.414A','T40.414D','T40.414S','T40.415A','T50.901A','T50.902A','T40.2X5A',
'T40.2X5D','T40.2X5S','T39.91XA','T39.92XA','T40.0X1A','T40.601A','T40.601D','T40.601S','T40.602A','T40.602D','T40.602S','T40.603A','T40.603D',
'T40.603S','T40.604A','T40.604D','T40.604S','T40.1','T40.1X','T40.1X1','T40.1X1A','T40.1X1D','T40.1X1S','T40.1X2','T40.1X2A','T40.1X2D',
'T40.1X2S','T40.1X4A','T40.1X4D','T40.1X4S','T40.1X5','T40.1X5A','T40.1X5D','T40.1X5S')
) oud where rk = 1 )

select csno into #main from cte_ouddx odd;
*/
select *,(select 'DY-' + dyr + '--mme-' + mmm    + ', ' AS 'data()'
from (
select
cast(dayyr as varchar(10)) dyr, cast(mme as varchar(15)) mmm
 from (
select sum( omi.MORPHINE_EQUIV_MG_DOSE) mme,
datepart(dy,omi.TAKEN_TIME) dayyr from order_med om
join mar_admin_info omi on om.order_med_id = omi.order_med_id
where PAT_ENC_CSN_ID = csn and omi.MORPHINE_EQUIV_MG_DOSE is not null
group by datepart(dy,omi.TAKEN_TIME) ) MM
) sss  FOR XML PATH('')
) MMEperDay,

	    LOWER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
   (select top 1 note_text
  from hno_note_text
  where note_id in((select top 1  note_id
  from hno_info  where pat_enc_csn_id = csn and ip_note_type_c = '4'))
  order by LINE )  ,'|',''),';',' '), ' • ',''),'  ',' '),',',' ')) HNP_NoteLst,
  LOWER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
 (select top 1 note_text
  from hno_note_text
  where note_id in((select top 1  note_id
  from hno_info  where pat_enc_csn_id = csn and ip_note_type_c = '19'))
   order by LINE )  ,'|',''),';',' '), ' • ',''),'  ',' '),',',' ')) EDNoteFrst

 from (
Select *,
case when ppp.hospdc in('20','301','302','303','304','305','40','41','42') then 0 else 1 end as DeathEnc,
 select * from CLARITY_MEDICATION cm where  phARM_CLASS_C IN ( '130','1012','633') AS OPIATE_AGONIST

replace((select cme.Name  + '--' + ROUTE + '--' +  HV_Discrete_Dose + ', ' AS 'data()'  FROM ORDER_MED om
join CLARITY_MEDICATION cme on cme.MEDICATION_ID = om.MEDICATION_ID
   where [PAT_ENC_CSN_ID] = csn  and PHARM_SUBCLASS_C = '490'  and om.order_status_c in('5','10','11') and
    om.ordering_date between adt_arrival_dttm and dateadd(dd,20,adt_arrival_dttm)
   FOR XML PATH('') ),'/','-') Narcan,
   replace((select cme.Name  + '--' +  HV_Discrete_Dose + '--' +  ', ' AS 'data()'  FROM ORDER_MED om
join CLARITY_MEDICATION cme on cme.MEDICATION_ID = om.MEDICATION_ID
   where [PAT_ENC_CSN_ID] = csn and  om.DESCRIPTION like '%HYDROMORPHON%'  and om.order_status_c in('5','10','11') and
    om.ordering_date between adt_arrival_dttm and dateadd(dd,20,adt_arrival_dttm)
   FOR XML PATH('') ),'/','-') Dilaudid,
    replace((select cme.Name  + '--' +  HV_Discrete_Dose + '--' +   ', ' AS 'data()'  FROM ORDER_MED om
join CLARITY_MEDICATION cme on cme.MEDICATION_ID = om.MEDICATION_ID
   where [PAT_ENC_CSN_ID] = csn and  om.DESCRIPTION like '%oxycodon%'  and om.order_status_c in('5','10','11') and
    om.ordering_date between adt_arrival_dttm and dateadd(dd,20,adt_arrival_dttm)
   FOR XML PATH('') ),'/','-') Oxycodone,
       replace((select cme.Name  + '--' +  HV_Discrete_Dose + '--' +   ', ' AS 'data()'  FROM ORDER_MED om
join CLARITY_MEDICATION cme on cme.MEDICATION_ID = om.MEDICATION_ID
   where [PAT_ENC_CSN_ID] = csn and  om.DESCRIPTION like '%buprenorph%'  and om.order_status_c in('5','10','11') and
    om.ordering_date between adt_arrival_dttm and dateadd(dd,20,adt_arrival_dttm)
   FOR XML PATH('') ),'/','-') bupren
   --T0lerance

 from (

select * from (



select ma.*,
pat.pat_mrn_id MRN,--ma.hospdc hospdcc,
 (select CRV.REASON_VISIT_NAME DX_NAME from CL_RSN_FOR_VISIT CRV where crv.REASON_VISIT_ID = (
select top 1 ENC_REASON_ID from PAT_ENC_RSN_VISIT ped where csn = ped.pat_enc_csn_id)) CC,
   datediff(mi,adt_arrival_dttm,deptm) ED_LOS,
    datediff(dd,hatm1,coalesce(hdtm1,getdate())) Hosp_LOS,
 datediff(yy,birth_date,adt_arrival_dttm) as encage,

 (Select top 1 Name from   ZC_SEX zs where zs.INTERNAL_ID = (Select top 1 sex_c from Patient where patient.pat_id = pid)) gender,

(SELECT DX_NAME  + ', ' AS 'data()'   FROM            dbo.PAT_ENC_DX INNER JOIN
  dbo.PAT_ENC AS JJ ON dbo.PAT_ENC_DX.PAT_ENC_CSN_ID = JJ.PAT_ENC_CSN_ID INNER JOIN
dbo.CLARITY_EDG ON dbo.PAT_ENC_DX.DX_ID = dbo.CLARITY_EDG.DX_ID
WHERE        (JJ.PAT_ENC_CSN_ID = csn ) FOR XML PATH('')) as DX_name



 from #oxydil ma join patient pat on ma.pid = pat.pat_id
 ) LLL
  --where dx_name like '%fentan%' or  dx_name like '%opiat%'  or  dx_name like '%opiod%'
   --or dx_name like '%overdos%' or  dx_name like '%narcot%'  or  dx_name like '%heroin%'
) PPP
) SSS

set nocount on;
IF OBJECT_ID('TEMPDB..#main') IS NOT NULL
   DROP TABLE #main;
   IF OBJECT_ID('TEMPDB..#mocsn') IS NOT NULL
   DROP TABLE #mocsn;
   IF OBJECT_ID('TEMPDB..#LRR') IS NOT NULL
   DROP TABLE #LRR;

with CTE_MG as (
select pe.pat_id pidMG, pat_enc_Csn_id csn,contact_date, (pat.pat_mrn_id) MRN,pat.EMPR_ID_CMT employment,
(SELECT NAME from  dbo.ZC_DISP_ENC_TYPE zde where pe.ENC_TYPE_C = zde.DISP_ENC_TYPE_C) enctype,
datediff(yy,birth_date,contact_date) as encage,
BP_SYSTOLIC,	BP_DIASTOLIC,	pULSE heart_rate,	WEIGHT Clinic_Weight,	HEIGHT, BMI, BSA ,

(select zpr.name from ZC_PATIENT_RACE zpr where zpr.PATIENT_RACE_C =
(select top 1 PATIENT_RACE_C from PATIENT_RACE pr where pr.pat_id = pe.PAT_ID))as race,
(Select top 1 Name from   ZC_SEX zs where zs.INTERNAL_ID = (Select top 1 sex_c from Patient where patient.pat_id = pe.pat_id)) gender
from Pat_enc pe join patient pat on pat.pat_id = pe.pat_id
where department_id = '1000035' --'1000058'
and Enc_Type_C in('101','76','75','109','105','250','3','51','19','8')
and contact_date between'8/21/2022' and '8/31/2022'
)
select * into #main from (
select * ,
	 coalesce( REPLACE((SELECT CURRENT_ICD10_LIST + ', ' AS 'data()'
 FROM            dbo.PAT_ENC_DX INNER JOIN
  dbo.PAT_ENC AS JJ ON dbo.PAT_ENC_DX.PAT_ENC_CSN_ID = JJ.PAT_ENC_CSN_ID INNER JOIN
dbo.CLARITY_EDG ON dbo.PAT_ENC_DX.DX_ID = dbo.CLARITY_EDG.DX_ID
WHERE        (JJ.PAT_ENC_CSN_ID =  csn )
FOR XML PATH('')),'<','<') ,
     (Select CURRENT_ICD10_LIST + ' - ' as 'data()'
 from clarity_edg ce
  join HSP_ACCT_DX_LIST hsp_dx on ce.dx_id = hsp_dx.dx_id
  where  hsp_dx.HSP_ACCOUNT_ID = (select top 1 HSP_ACCOUNT_ID from
  HSP_ACCOUNT HSP_ACCOUNT where HSP_ACCOUNT.PRIM_ENC_CSN_ID =  csn

  )
    for xml path('') )) ICD

 from CTE_MG) GGG
 where ICD like '%E10%' or ICD like '%E11%' or ICD like '%I10%' or ICD like '%B16%' or ICD like '%B17%' or
 ICD like '%B18%' or ICD like '%B19%' or ICD like '%K74.6%' or ICD like '%I50%' or ICD like '%Z71.7%' or ICD like '%R80%'

 ;

with cte_csn as (select csn csnx
--, pidMG,ma.CONTACT_DATE
from #main ma join pat_enc pe on pe.PAT_ID = pidMg and
pe.CONTACT_DATE between dateadd(m,-6,ma.contact_date) and  dateadd(m,2,ma.contact_date)
)

select csnx into #mocsn from cte_csn ;


WITH cte_lrr AS (
    SELECT
        ores.pat_enc_csn_id AS csnop,ores.pat_id pido,
        --op.order_proc_id,
        cc.name,
        cc.component_id,
        ores.result_time,
        ores.ord_num_value AS result_num,
        ores.ord_value AS result_var,
        ROW_NUMBER() OVER (PARTITION BY ores.pat_enc_csn_id, ores.component_id ORDER BY ores.result_time) AS rk
    FROM #mocsn cov
    --JOIN clarity..order_proc op
    JOIN clarity..order_results ores ON ores.pat_enc_csn_id = cov.csnx
    JOIN clarity..clarity_component cc ON cc.component_id = ores.component_id
    JOIN clarity..pat_enc peh ON peh.pat_enc_csn_id = ores.pat_enc_csn_id
    WHERE ores.RESULT_DATE is not null
	--op.future_or_stand IS NULL --     AND op.instantiated_time IS NOT NULL
        --AND (op.order_status_c <> '4' OR op.order_status_c IS NULL)
),
cte_lrr_pivot AS (
    SELECT
        csnop,(select top 1 pat_id from pat_enc pe where pe.pat_enc_Csn_id = csnop) pidx,
  [96] as AFR_AMER_EGFR,
[1746] as AceRec2,
[84469] as AceBlockAb,
[100168] as AceRecAb,
[1510312] as CHOLESTEROL_TOTAL,
[1510387] as CRYSTALS,
[1510651] as GLOBULIN,
[1526068] as BLOOD_UREA_NITROGEN,
[1526212] as CO2,
[1526296] as CREATININE,
[1526664] as HEMOGLOBIN_A1C,
[1534071] as CREATININE_URINE,
[1534081] as POTASSIUM,
[1534098] as SODIUM,
[1534101] as CHLORIDE,
[1534435] as HEMOGLOBIN,
[1551409] as BLOOD_UA,
[1551411] as UROBILINOGEN_UA,
[1551412] as PROTEIN_UA,
[1551414] as LEUKOCYTE_ESTERASE_UA,
[1551415] as PH_UA,
[1552029] as RBC_UA,
[1552030] as WBC_UA,
[1553957] as URINE_PROTEIN_,
[1557711] as MICROALBUMIN_URINE,
[1557742] as MICROALBUMIN_CREATININE_RATIO,
[1557760] as CHOLESTEROL,
[1557763] as CHOLESTEROL_HDL_RATIO,
[1558175] as BUN,
[1726268] as HDL_CHOLESTEROL,
[1740200] as NON_AFR_AM_EGFR,
[1806667] as AceBlok2,
[1810043] as CREATININE_RANDOM_U,
[1810166] as CASTS,
[1810550] as PROTEIN_CREAT_RATIO,
[1810649] as PROTEIN_TOTAL,
[1810650] as ALBUMIN,
[1811467] as NON_HDL_CHOL__LDLVLDL,
[2000000] as AFR_AM_EGFR,
[2100137] as A1C,
[2100360] as BILIRUBIN_URINE,
[2100372] as CARBON_DIOXIDE,
[2100383] as CHOL_HDLC_RATIO,
[2100758] as TRIGLYCERIDES,
[10000036] as CREAT_GFR,
[10000120] as KETONEU,
[10000206] as TOT_PROT,
[10000211] as TRIG,
[10000242] as EST_GLOMERULAR_FILTRATION_RATE,
[11001494] as UREA_NITROGEN_BUN,
[11001543] as WHITE_BLOOD_CELLS


    FROM (
        SELECT csnop, component_id, result_var
        FROM cte_lrr
        WHERE rk = 1
    ) AS tab
    PIVOT (
        MAX(result_var) FOR component_id IN ([96],[1746],[84469],[100168],[1510312],[1510387],
[1510651],
[1526068],
[1526212],
[1526296],
[1526664],
[1534071],
[1534081],
[1534098],
[1534101],
[1534435],
[1551409],
[1551411],
[1551412],
[1551414],
[1551415],
[1552029],
[1552030],
[1553957],
[1557711],
[1557742],
[1557760],
[1557763],
[1558175],
[1726268],
[1740200],
[1806667],
[1810043],
[1810166],
[1810550],
[1810649],
[1810650],
[1811467],
[2000000],
[2100137],
[2100360],
[2100372],
[2100383],
[2100758],
[10000036],
[10000120],
[10000206],
[10000211],
[10000242],
[11001494],
[11001543]
        )
    ) AS pivot_table
)
SELECT * INTO #LRR
FROM cte_lrr_pivot;
--select * from #LRR

select * ,ROW_NUMBER() OVER (PARTITION BY pidmg ORDER BY contact_date desc) as RK,
(select top 1 order_inst from order_proc op where op.proc_id = '131' and op.PAT_ID = pidmg) Neph_ref_date,
(select top 1 description from order_med om where
om.pat_enc_csn_id = csn and ordering_mode_c = 1 -- and order_inst < contact_date
and om.MEDICATION_ID in ((select MEDICATION_ID from clarity..clarity_medication where pharm_class_c in('487','1061') group by MEDICATION_ID))
) ARB,
(select top 1 description from order_med om where
om.pat_enc_csn_id = csn and ordering_mode_c = 1 -- and order_inst < contact_date
and om.MEDICATION_ID in ((select MEDICATION_ID from clarity..clarity_medication where pharm_class_c in('9','1049') group by MEDICATION_ID))
) ACEi,
(select top 1 description from order_med om where
om.pat_enc_csn_id = csn and ordering_mode_c = 1 -- and order_inst < contact_date
and om.MEDICATION_ID in ((select MEDICATION_ID from clarity..clarity_medication where pharm_class_c in('1327','1280') group by MEDICATION_ID))
) SGLTi,
(select top 1 description from order_med om where
om.pat_enc_csn_id = csn and ordering_mode_c = 1 -- and order_inst < contact_date
and om.MEDICATION_ID in ((select MEDICATION_ID from clarity..clarity_medication where pharm_class_c in('919','1345') group by MEDICATION_ID))
) GLPi,



(select fhh.FH + ' - ' as 'data()'
from (SELECT (Select top 1 name from ZC_MEDICAL_HX zmh where zmh.MEDICAL_HX_C= fhx.MEDICAL_HX_C)
+ ':' +
(Select top 1 name from ZC_relation zcr where zcr.RELATION_C =  fhx.RELATION_C) FH
FROM FAMILY_HX fhx where PAT_ENC_CSN_ID = Csn  group by    [MEDICAL_HX_C]      ,[RELATION_C]
) fhh
for xml path('') ) FHX,
	 (SELECT        TOP (1) clarity..V_CUBE_D_PAYOR.Financial_Class
  FROM            clarity..PAT_ACCT_CVG INNER JOIN
  clarity..V_CUBE_D_PAYOR ON clarity..PAT_ACCT_CVG.PAYOR_ID = clarity..V_CUBE_D_PAYOR.PAYOR_ID
   WHERE        (clarity..PAT_ACCT_CVG.PAT_ID = PIDMG)
     ORDER BY clarity..PAT_ACCT_CVG.LINE DESC) AS INS,

 coalesce( REPLACE((SELECT DX_NAME + ', ' AS 'data()'
 FROM            dbo.PAT_ENC_DX INNER JOIN
  dbo.PAT_ENC AS JJ ON dbo.PAT_ENC_DX.PAT_ENC_CSN_ID = JJ.PAT_ENC_CSN_ID INNER JOIN
dbo.CLARITY_EDG ON dbo.PAT_ENC_DX.DX_ID = dbo.CLARITY_EDG.DX_ID
WHERE        (JJ.PAT_ENC_CSN_ID =  csn )
FOR XML PATH('')),'<','<') ,
     (Select dx_name + ' - ' as 'data()'
 from clarity_edg ce
  join HSP_ACCT_DX_LIST hsp_dx on ce.dx_id = hsp_dx.dx_id
  where  hsp_dx.HSP_ACCOUNT_ID = (select top 1 HSP_ACCOUNT_ID from
  HSP_ACCOUNT HSP_ACCOUNT where HSP_ACCOUNT.PRIM_ENC_CSN_ID =  csn

  )
    for xml path('') )) DX_LIST_All,
	 coalesce( REPLACE((SELECT CURRENT_ICD10_LIST + ', ' AS 'data()'
 FROM            dbo.PAT_ENC_DX INNER JOIN
  dbo.PAT_ENC AS JJ ON dbo.PAT_ENC_DX.PAT_ENC_CSN_ID = JJ.PAT_ENC_CSN_ID INNER JOIN
dbo.CLARITY_EDG ON dbo.PAT_ENC_DX.DX_ID = dbo.CLARITY_EDG.DX_ID
WHERE        (JJ.PAT_ENC_CSN_ID =  csn )
FOR XML PATH('')),'<','<') ,
     (Select CURRENT_ICD10_LIST + ' - ' as 'data()'
 from clarity_edg ce
  join HSP_ACCT_DX_LIST hsp_dx on ce.dx_id = hsp_dx.dx_id
  where  hsp_dx.HSP_ACCOUNT_ID = (select top 1 HSP_ACCOUNT_ID from
  HSP_ACCOUNT HSP_ACCOUNT where HSP_ACCOUNT.PRIM_ENC_CSN_ID =  csn

  )
    for xml path('') )) ICD_LIST_All
	from #main ma left outer join #LRR lrr on ma.pidMG = LRR.pidx




----- File: APP_Daily_Monthly.rdl -----
Select Mid_name,EDsite,yyear,mmonth,dday,count(csn) patients,avg(ESI *1.0) ESIavg from (
select cast(esi as int) ESI,yyear,mmonth,dday, csn,EDsite,
coalesce(keymid_name,'other') Mid_Name

 from (
select coalesce(fed.ACUITY_LEVEL_C,'4') esi,fed.ADT_ARRIVAL_DTTM,dee.ROOMED_DTTM,dee.TRIAGE_END_DTTM,
datepart(yy,coalesce(dee.roomed_dttm,fed.adt_arrival_dttm)) yyear,
datepart(mm,fed.adt_arrival_date) mmonth,datepart(dd,fed.adt_arrival_dttm) dday,
fed.PAT_ENC_CSN_ID csn,fed.pat_id, fed.ED_DISPOSITION_C,dee.KEY_MIDLEVEL_ID,
case when fed.FIRST_EMERGENCY_DEPARTMENT_ID like '3050047' then 'TC'
 when fed.FIRST_EMERGENCY_DEPARTMENT_ID like '3050038' then 'EC'
  when fed.FIRST_EMERGENCY_DEPARTMENT_ID like '3050218' then 'JC'
   --when fed.FIRST_EMERGENCY_DEPARTMENT_ID like '3070021' then 'CHH'
    end as EDsite,
(Select top 1 prov_name from clarity_SER cs where cs.PROV_ID = KEY_MIDLEVEL_ID) KeyMid_name
 from f_ed_encounters fed
join dm_ed_enc dee on dee.pat_enc_Csn_id = fed.PAT_ENC_CSN_ID

where fed.ADT_ARRIVAL_DATE between @Start and @End and fed.FIRST_EMERGENCY_DEPARTMENT_ID in('3050047','3050038','3050218')
) PP where KEY_MIDLEVEL_ID is not null
) QQ group by Mid_name,EDsite,yyear,mmonth,dday

----- File: DelinqChartsEML.rdl -----
with cte_main as (
select top 250 csn1,cast(Last_Update_TM as varchar(35)) UPD_TM,not_signed,notComplete,no_MDM,no_HPI,no_exam,no_attest,no_proc_attest,UCL_Filed,
cast(ADT_ARRIVAL_DTTM as varchar(35)) ARR_TM,DISPO,ED_Site,First_Att,Attd_long,mrn,coalesce(mEMAIL2L,'NA') midlevel,
CASE
when len(coalesce(mEMAIL2L,'NA')) > 5 and COALESCE(no_attest,'0') = '0' then mEMAIL2L
when len(coalesce(mEMAIL2L,'NA')) > 5 and First_Att = 'NA' then mEMAIL2L
when len(coalesce(mEMAIL2L,'NA')) > 5 and COALESCE(no_attest,'0') = '1' then EMAIL2L
else (Case when EMAIL2L is null then 'WAYNE.SATZ@TUHS.TEMPLE.EDU' else EMAIL2L end)  end as EMAILL ,APP
from (
select 'csn-' + cast(csn as varchar(12)) csn1,Last_Update_TM,
COALESCE(UCL,'0') UCL,
COALESCE(not_signed,'0') not_signed,
COALESCE(notComplete,'0') notComplete,
COALESCE(no_MDM,'0') no_MDM,
COALESCE(no_HPI,'0') no_HPI,
COALESCE(no_exam,'0') no_exam,
COALESCE(no_attest,'0') no_attest,
COALESCE(no_proc_attest,'0') no_proc_attest,
COALESCE(UCL_Filed,'0') UCL_Filed,
ADT_ARRIVAL_DTTM,DISPO,

case when FIRST_EMERGENCY_DEPARTMENT_ID = '3050047' then 'TC'
when FIRST_EMERGENCY_DEPARTMENT_ID = '3050038' then 'EC'
when FIRST_EMERGENCY_DEPARTMENT_ID = '3050218' then 'JC'  end ED_Site,
First_Att,Attd_long,pMRN,lnameD,	FirstN	,mrn,midlevel,sflag,
FirstN + '.' + Case when left(lnameD, 4) like 'Del%' then 'DelPortal'
when left(lnameD, 4) like 'CHAI%' then 'Arnold'
when left(lnameD, 4) like 'FRIE%' then 'Friend2'
when left(lnameD, 4) like 'MURP%' then 'Murphy2'
when left(lnameD, 4) like 'MEND%' then 'Mendez2'
when left(lnameD, 4) like 'BECK%' then 'Becker2'

 else lnameD end  + '@TUHS.TEMPLE.EDU'   as EMAIL2L,


 mFirstN + '.' + Case when left(mlnameD, 4) like 'Del%' then 'DelPortal'
when left(mlnameD, 4) like 'CHAI%' then 'Arnold'
 else mlnameD end  + '@TUHS.TEMPLE.EDU'   as mEMAIL2L,APP


 from (
select ww.csn,Last_Update_TM,UCL,not_signed,notComplete,no_MDM,no_HPI,no_exam,no_attest,no_proc_attest,
coalesce(not_signed,no_MDM,no_HPI,no_exam,no_attest,no_proc_attest) sflag,
UCL_Filed,ADT_ARRIVAL_DTTM,
case when ED_DISPOSITION_C = '1' then 'DC'
when ED_DISPOSITION_C = '2' then 'TRN'
when ED_DISPOSITION_C = '3' then 'ADM'
when ED_DISPOSITION_C = '4' then 'AMA'
when ED_DISPOSITION_C = '8' then 'EXP'
when ED_DISPOSITION_C = '10' then 'OBS'
when ED_DISPOSITION_C = '20' then 'CRC'
else 'OTH' end DISPO,
FIRST_EMERGENCY_DEPARTMENT_ID,COALESCE(First_Att,'NA') First_Att,COALESCE(Attd_long,'NA') Attd_long,pMRN,midlevel,midlevel as APP,

                CASE
                    WHEN LEN(First_Att) > 2 THEN REPLACE(REPLACE(LEFT(First_Att, CHARINDEX(' ', First_Att)), ',', ''), ' ', '')
                    ELSE 'SATZ'
                END AS lnameD,
                CASE
                    WHEN LEN(midlevel) > 2 THEN REPLACE(REPLACE(LEFT(midlevel, CHARINDEX(' ', midlevel)), ',', ''), ' ', '')
                    ELSE 'SATZ'
                END AS mlnameD,
                CASE
                    WHEN CHARINDEX(',', First_Att) > 0 THEN LTRIM(SUBSTRING(First_Att, CHARINDEX(',', First_Att) + 1, LEN(First_Att)))
                    ELSE First_Att
                END AS FirstN,
                CASE
                    WHEN CHARINDEX(',', midlevel) > 0 THEN LTRIM(SUBSTRING(midlevel, CHARINDEX(',', midlevel) + 1, LEN(midlevel)))
                    ELSE midlevel
                END AS mFirstN,


 pat_mrn_ID mrn from (
SELECT
    hh.csn,
   -- MAX(hh.msval) AS msval,
    MAX(hh.Last_Update_TM) AS Last_Update_TM,
        MAX(CASE WHEN hh.metric_id = '88024' THEN hh.msval END) AS UCL,
    MAX(CASE WHEN hh.metric_id = '160649365' THEN hh.msval END) AS not_signed,
    MAX(CASE WHEN hh.metric_id = '160649366' THEN hh.msval END) AS notComplete,
    MAX(CASE WHEN hh.metric_id = '160649367' THEN hh.msval END) AS no_MDM,
    MAX(CASE WHEN hh.metric_id = '160649368' THEN hh.msval END) AS no_HPI,
    MAX(CASE WHEN hh.metric_id = '160649369' THEN hh.msval END) AS no_exam,
    MAX(CASE WHEN hh.metric_id = '160659361' THEN hh.msval END) AS no_attest,
    MAX(CASE WHEN hh.metric_id = '160659461' THEN hh.msval END) AS no_proc_attest,
    MAX(CASE WHEN hh.metric_id = '160684249' THEN hh.msval END) AS UCL_Filed,
    MAX(fed.ADT_ARRIVAL_DTTM) AS ADT_ARRIVAL_DTTM,
    MAX(fed.ED_DISPOSITION_C) AS ED_DISPOSITION_C,
    MAX(fed.FIRST_EMERGENCY_DEPARTMENT_ID) AS FIRST_EMERGENCY_DEPARTMENT_ID,
    MAX(case when cs_att_first.prov_name like 'HART, BRENDAN GERARD' then 'HART, BRENDAN'
	when cs_att_first.prov_name like 'GOLDSTEIN, SCOTT I' then 'GOLDSTEIN, SCOTT' else cs_att_first.prov_name end
	) AS First_Att,
    MAX(cs_attd_long.prov_name) AS Attd_long,
	MAX(case when cs_mid.prov_name like 'Jones%' then 'Jones, Melora' else cs_mid.prov_name end) AS Midlevel,
	 fed.pat_id pMRN
FROM (
SELECT FIRST_INCLUDE_DTTM,last_update_dttm,rdm.metrics_id metric_id,rdm.METRIC_STRING_VALUE msval,rdm.line line2,rdm.METRIC_LAST_UPD_TM Last_Update_TM,
	rdata.record_id,rmem.line line1,rdata.NETWORKED_ID pidr, rdata.RECORD_CREATION_DT contact_date,networked_CSN csn
   FROM REG_DATA_MEMBERSHP rmem INNER JOIN REGISTRY_DATA_INFO rdata
    ON rmem.RECORD_ID=rdata.RECORD_ID
	left outer join REG_DATA_METRICS rdm on rdata.record_id = rdm.RECORD_ID
	 WHERE rmem.REGISTRY_STATUS_C=1
	and REGISTRY_ID in(100382) and  rdata.RECORD_CREATION_DT between Dateadd(d,-14,getdate()) and Dateadd(d,-4,getdate())
	and metrics_ID in(49364,160649364,49370,82080,88001,88024,160649365,160649366,160649367,160649368,160649369,160659361,160659461,160684249,160688023)
	) hh
	join f_ed_encounters fed on fed.PAT_ENC_CSN_ID = csn
	left outer join DM_ED_ENC dee on dee.pat_enc_Csn_id = csn

LEFT JOIN clarity_ser cs_att_first ON cs_att_first.prov_id = fed.LONGEST_ED_ATTEND_PROV_ID
LEFT JOIN clarity_ser cs_attd_long ON cs_attd_long.prov_id = fed.FIRST_ED_ATTEND_PROV_ID
LEFT JOIN clarity_ser cs_mid ON cs_mid.prov_id = dee.KEY_MIDLEVEL_ID
where fed.FIRST_EMERGENCY_DEPARTMENT_ID in ('3050047','3050038','3050218')
group by hh.csn,fed.pat_id
) WW join patient pat on pat.pat_id = pMRN
) NN where sflag is not null
) KKF    where  (case when len(coalesce(mEMAIL2L,'NA')) > 5 and no_MDM = '1' and not_signed ='0' and no_exam = '0' and no_attest = '0' then 1 else
(case when no_MDM = '1'  and not_signed ='0' and no_exam = '0' and no_attest = '0' and no_proc_attest = '0' then 1 else
 (case when coalesce(First_Att,mEMAIL2L,'NA' ) = 'NA' then 1 else (case when NotComplete = '0' and not_signed = '1' then 0 else
 (case when notComplete = '0' then 1 else '0' end) end
 ) end) end) end  = 0)
 -- and (First_Att like '%deangel%' or First_Att like '%satz%' or First_Att like '%king%' or First_Att like '%labor%' or First_Att like '%wald%' or First_Att like '%Allan%' or First_Att like '%schwell%')
 ),
 CTE_EMAIL as (
 select emaill EML from CTE_main cm group by emaill
 )
 ,CTE_MID as (
  select midlevel EML from CTE_main cmm where midlevel not like 'NA' group by midlevel
 ),
 cte_emal as (

    SELECT '1' AS EML,
           (
               SELECT EML + ';'
               FROM (
                   SELECT EML FROM CTE_EMAIL
                   UNION
                   SELECT EML FROM CTE_MID
               ) AS SubQuery
               FOR XML PATH('')
           ) AS emlData

 )
 select Left(EMLALL,LEN(EMLALL) -1) EMLALL  from (
select (select top 1 emlData from cte_emal cme) EMLALL
 from cte_main cmm ) cmB group by EMLALL



----- File: TUH_ROOM_OCCUP_MN_MNperHrOvG1.rdl -----
DECLARE @STDT as datetime = dateadd(d,-1,@EVALDT); --'8/17/2020' ; --to get 1 day results from 1 day after this
DECLARE @ENDDT as datetime =  dateadd(d,1,@EVALDT) ;--'8/19/2020' ;

 IF OBJECT_ID('TEMPDB..#rmmap') IS NOT NULL
      DROP TABLE #rmmap;
 IF OBJECT_ID('TEMPDB..#tempF') IS NOT NULL
      DROP TABLE #tempf;
	   IF OBJECT_ID('TEMPDB..#WR') IS NOT NULL
      DROP TABLE #WR;
select count(bed_csn_id) cnt,room_id,Bed_id,rm
into #rmmap
from (
select ca.room_id, Ca.bed_id,ca.BED_CSN_ID,(select top 1 cr.Room_name
from  clarity..clarity_rom cr where  ca.room_id = cr.room_id) rm
  FROM [Clarity].[dbo].clarity_adt ca

  where ca.department_id = '3050047' and effective_time between dateadd(mm,-3,@EVALDT) and dateadd(d,-1,@EVALDT)
) dd --where room_id in(@ROOM)
group by room_id,Bed_id,rm

order by rm
;

with cte_room as (select room_csn_id
                    from clarity..clarity_rom
                   where room_id in((select room_id from #rmmap where
   case when rm like 'DB%' then 0 else (case when rm like 'W%' then 0 else (case when rm IN('RH01','RH02') then 1 else (case when rm like 'OF%' then 0 else (case when rm like 'RT%' then 0 else (case when rm like '%H%' then 0 else (case when rm like '%34%' then 0 else 1 end) end) end) end) end) end) end = 1  ))

),

cte_2 as (
 select
 ROW_NUMBER() OVER (PARTITION BY ca.PAT_ENC_CSN_ID ORDER BY min(ca.effective_time)) RK,
 ca.pat_enc_csn_id PAT_ENC_CSN_ID,ca.ROOM_ID,
                         min(ca.effective_time) REAL_BED_TIME
		   from clarity..clarity_adt ca left outer join clarity..clarity_adt ca2 on ca2.pat_enc_csn_id = ca.pat_enc_csn_id
          and ca2.event_type_c = 1    and ca2.event_subtype_c <> 2
		  and exists (select 'x' from cte_room cr2 where cr2.room_csn_id = ca2.room_csn_id)
      where ca.effective_time between @STDT and @ENDDT
                    --and ca.event_type_c in (1, 3)
                    and ca.event_subtype_c <> 2
                    and exists (select 'x' from cte_room cr where cr.room_csn_id = ca.room_csn_id)
         group by ca.pat_enc_csn_id,ca.effective_time,ca.room_id


			)

select
ROW_NUMBER() OVER (PARTITION BY Room ORDER BY mnRmTm) RKRM,
COALESCE((case when datepart(dd,mnRmTm) < coalesce(datepart(d,mxRmTm),datepart(d,mnRmTm)) then datediff(mi,CAST(mxRmTm as DATE),mxRmTm) else null  end),DfRmTm) as DayRoomTm,
--case when datepart(dd,mnRmTm) < coalesce(datepart(d,mxRmTm),datepart(d,mnRmTm)) then datediff(mi,CAST(mxRmTm as DATE),mxRmTm) else null  end as CrossedPrevDay,
--case when datepart(dd,mxRmTm) < datepart(d,CAST(mxRmTm as DATE)) then datediff(mi,dateadd(d,1,CAST(mxRmTm as DATE)),mxRmtm) else 0  end as CrossedNextDay,
pat_enc_csn_id, Room, rmMnd,rmMnHr,rmMxd,rmMxHr,esi,
case when ed_disposition_c in('3','10','4') then 'Disp' else 'Disp' end as ed_disposition_c,

case
when datediff(mi,mnRmTm,dateadd(hh,0,@EVALDT)) > 0  and mxRmTm > dateadd(hh,1,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,0,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,0,@EVALDT) and dateadd(hh,1,@EVALDT) then datediff(mi,dateadd(hh,0,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,0,@EVALDT) and dateadd(hh,1,@EVALDT) and mxRmTm between dateadd(hh,0,@EVALDT) and dateadd(hh,1,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,0,@EVALDT) and dateadd(hh,1,@EVALDT) and mxRmTm > dateadd(hh,1,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,1,@EVALDT))
else 0 end as RmOcc_MN_1aT

,
case
when datediff(mi,mnRmTm,dateadd(hh,1,@EVALDT)) > 0  and mxRmTm > dateadd(hh,2,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,1,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,1,@EVALDT) and dateadd(hh,2,@EVALDT) then datediff(mi,dateadd(hh,1,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,1,@EVALDT) and dateadd(hh,2,@EVALDT) and mxRmTm between dateadd(hh,1,@EVALDT) and dateadd(hh,2,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,1,@EVALDT) and dateadd(hh,2,@EVALDT) and mxRmTm > dateadd(hh,2,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,2,@EVALDT))
else 0 end as RmOcc_1aT_2aT

,
case
when datediff(mi,mnRmTm,dateadd(hh,2,@EVALDT)) > 0  and mxRmTm > dateadd(hh,3,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,2,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,2,@EVALDT) and dateadd(hh,3,@EVALDT) then datediff(mi,dateadd(hh,2,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,2,@EVALDT) and dateadd(hh,3,@EVALDT) and mxRmTm between dateadd(hh,2,@EVALDT) and dateadd(hh,3,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,2,@EVALDT) and dateadd(hh,3,@EVALDT) and mxRmTm > dateadd(hh,3,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,3,@EVALDT))
else 0 end as RmOcc_2aT_3aT

,
case
when datediff(mi,mnRmTm,dateadd(hh,3,@EVALDT)) > 0  and mxRmTm > dateadd(hh,4,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,3,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,3,@EVALDT) and dateadd(hh,4,@EVALDT) then datediff(mi,dateadd(hh,3,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,3,@EVALDT) and dateadd(hh,4,@EVALDT) and mxRmTm between dateadd(hh,3,@EVALDT) and dateadd(hh,4,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,3,@EVALDT) and dateadd(hh,4,@EVALDT) and mxRmTm > dateadd(hh,4,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,4,@EVALDT))
else 0 end as RmOcc_3aT_4aT

,
case
when datediff(mi,mnRmTm,dateadd(hh,4,@EVALDT)) > 0  and mxRmTm > dateadd(hh,5,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,4,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,4,@EVALDT) and dateadd(hh,5,@EVALDT) then datediff(mi,dateadd(hh,4,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,4,@EVALDT) and dateadd(hh,5,@EVALDT) and mxRmTm between dateadd(hh,4,@EVALDT) and dateadd(hh,5,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,4,@EVALDT) and dateadd(hh,5,@EVALDT) and mxRmTm > dateadd(hh,5,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,5,@EVALDT))
else 0 end as RmOcc_4aT_5T

,
case
when datediff(mi,mnRmTm,dateadd(hh,5,@EVALDT)) > 0  and mxRmTm > dateadd(hh,6,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,5,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,5,@EVALDT) and dateadd(hh,6,@EVALDT) then datediff(mi,dateadd(hh,5,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,5,@EVALDT) and dateadd(hh,6,@EVALDT) and mxRmTm between dateadd(hh,5,@EVALDT) and dateadd(hh,6,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,5,@EVALDT) and dateadd(hh,6,@EVALDT) and mxRmTm > dateadd(hh,6,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,6,@EVALDT))
else 0 end as RmOcc_5aT_6T

,
case
when datediff(mi,mnRmTm,dateadd(hh,6,@EVALDT)) > 0  and mxRmTm > dateadd(hh,7,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,6,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,6,@EVALDT) and dateadd(hh,7,@EVALDT) then datediff(mi,dateadd(hh,6,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,6,@EVALDT) and dateadd(hh,7,@EVALDT) and mxRmTm between dateadd(hh,6,@EVALDT) and dateadd(hh,7,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,6,@EVALDT) and dateadd(hh,7,@EVALDT) and mxRmTm > dateadd(hh,7,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,7,@EVALDT))
else 0 end as RmOcc_6aT_7aT

,
case
when datediff(mi,mnRmTm,dateadd(hh,7,@EVALDT)) > 0  and mxRmTm > dateadd(hh,8,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,7,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,7,@EVALDT) and dateadd(hh,8,@EVALDT) then datediff(mi,dateadd(hh,7,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,7,@EVALDT) and dateadd(hh,8,@EVALDT) and mxRmTm between dateadd(hh,7,@EVALDT) and dateadd(hh,8,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,7,@EVALDT) and dateadd(hh,8,@EVALDT) and mxRmTm > dateadd(hh,8,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,8,@EVALDT))
else 0 end as RmOcc_7aT_8aT

,
case
when datediff(mi,mnRmTm,dateadd(hh,8,@EVALDT)) > 0  and mxRmTm > dateadd(hh,9,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,8,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,8,@EVALDT) and dateadd(hh,9,@EVALDT) then datediff(mi,dateadd(hh,8,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,8,@EVALDT) and dateadd(hh,9,@EVALDT) and mxRmTm between dateadd(hh,8,@EVALDT) and dateadd(hh,9,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,8,@EVALDT) and dateadd(hh,9,@EVALDT) and mxRmTm > dateadd(hh,9,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,9,@EVALDT))
else 0 end as RmOcc_8aT_9aT

,
case
when datediff(mi,mnRmTm,dateadd(hh,9,@EVALDT)) > 0  and mxRmTm > dateadd(hh,10,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,9,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,9,@EVALDT) and dateadd(hh,10,@EVALDT) then datediff(mi,dateadd(hh,9,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,9,@EVALDT) and dateadd(hh,10,@EVALDT) and mxRmTm between dateadd(hh,9,@EVALDT) and dateadd(hh,10,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,9,@EVALDT) and dateadd(hh,10,@EVALDT) and mxRmTm > dateadd(hh,10,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,10,@EVALDT))
else 0 end as RmOcc_9aT_10aT

,
case
when datediff(mi,mnRmTm,dateadd(hh,10,@EVALDT)) > 0  and mxRmTm > dateadd(hh,11,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,10,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,10,@EVALDT) and dateadd(hh,11,@EVALDT) then datediff(mi,dateadd(hh,10,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,10,@EVALDT) and dateadd(hh,11,@EVALDT) and mxRmTm between dateadd(hh,10,@EVALDT) and dateadd(hh,11,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,10,@EVALDT) and dateadd(hh,11,@EVALDT) and mxRmTm > dateadd(hh,11,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,11,@EVALDT))
else 0 end as RmOcc_10aT_11aT

,
case
when datediff(mi,mnRmTm,dateadd(hh,11,@EVALDT)) > 0  and mxRmTm > dateadd(hh,12,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,11,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,11,@EVALDT) and dateadd(hh,12,@EVALDT) then datediff(mi,dateadd(hh,11,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,11,@EVALDT) and dateadd(hh,12,@EVALDT) and mxRmTm between dateadd(hh,11,@EVALDT) and dateadd(hh,12,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,11,@EVALDT) and dateadd(hh,12,@EVALDT) and mxRmTm > dateadd(hh,12,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,12,@EVALDT))
else 0 end as RmOcc_11aT_12pT

,
case
when datediff(mi,mnRmTm,dateadd(hh,12,@EVALDT)) > 0  and mxRmTm > dateadd(hh,13,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,12,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,12,@EVALDT) and dateadd(hh,13,@EVALDT) then datediff(mi,dateadd(hh,12,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,12,@EVALDT) and dateadd(hh,13,@EVALDT) and mxRmTm between dateadd(hh,12,@EVALDT) and dateadd(hh,13,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,12,@EVALDT) and dateadd(hh,13,@EVALDT) and mxRmTm > dateadd(hh,13,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,13,@EVALDT))
else 0 end as RmOcc_12pT_13pT

,
case
when datediff(mi,mnRmTm,dateadd(hh,13,@EVALDT)) > 0  and mxRmTm > dateadd(hh,14,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,13,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,13,@EVALDT) and dateadd(hh,14,@EVALDT) then datediff(mi,dateadd(hh,13,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,13,@EVALDT) and dateadd(hh,14,@EVALDT) and mxRmTm between dateadd(hh,13,@EVALDT) and dateadd(hh,14,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,13,@EVALDT) and dateadd(hh,14,@EVALDT) and mxRmTm > dateadd(hh,14,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,14,@EVALDT))
else 0 end as RmOcc_13pT_14pT

,
case
when datediff(mi,mnRmTm,dateadd(hh,14,@EVALDT)) > 0  and mxRmTm > dateadd(hh,15,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,14,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,14,@EVALDT) and dateadd(hh,15,@EVALDT) then datediff(mi,dateadd(hh,14,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,14,@EVALDT) and dateadd(hh,15,@EVALDT) and mxRmTm between dateadd(hh,14,@EVALDT) and dateadd(hh,15,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,14,@EVALDT) and dateadd(hh,15,@EVALDT) and mxRmTm > dateadd(hh,15,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,15,@EVALDT))
else 0 end as RmOcc_14pT_15pT

,
case
when datediff(mi,mnRmTm,dateadd(hh,15,@EVALDT)) > 0  and mxRmTm > dateadd(hh,16,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,15,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,15,@EVALDT) and dateadd(hh,16,@EVALDT) then datediff(mi,dateadd(hh,15,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,15,@EVALDT) and dateadd(hh,16,@EVALDT) and mxRmTm between dateadd(hh,15,@EVALDT) and dateadd(hh,16,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,15,@EVALDT) and dateadd(hh,16,@EVALDT) and mxRmTm > dateadd(hh,16,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,16,@EVALDT))
else 0 end as RmOcc_15pT_16pT

,
case
when datediff(mi,mnRmTm,dateadd(hh,16,@EVALDT)) > 0  and mxRmTm > dateadd(hh,17,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,16,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,16,@EVALDT) and dateadd(hh,17,@EVALDT) then datediff(mi,dateadd(hh,16,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,16,@EVALDT) and dateadd(hh,17,@EVALDT) and mxRmTm between dateadd(hh,16,@EVALDT) and dateadd(hh,17,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,16,@EVALDT) and dateadd(hh,17,@EVALDT) and mxRmTm > dateadd(hh,17,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,17,@EVALDT))
else 0 end as RmOcc_16pT_17pT

,
case
when datediff(mi,mnRmTm,dateadd(hh,17,@EVALDT)) > 0  and mxRmTm > dateadd(hh,18,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,17,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,17,@EVALDT) and dateadd(hh,18,@EVALDT) then datediff(mi,dateadd(hh,17,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,17,@EVALDT) and dateadd(hh,18,@EVALDT) and mxRmTm between dateadd(hh,17,@EVALDT) and dateadd(hh,18,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,17,@EVALDT) and dateadd(hh,18,@EVALDT) and mxRmTm > dateadd(hh,18,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,18,@EVALDT))
else 0 end as RmOcc_17pT_18pT

,
case
when datediff(mi,mnRmTm,dateadd(hh,18,@EVALDT)) > 0  and mxRmTm > dateadd(hh,19,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,18,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,18,@EVALDT) and dateadd(hh,19,@EVALDT) then datediff(mi,dateadd(hh,18,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,18,@EVALDT) and dateadd(hh,19,@EVALDT) and mxRmTm between dateadd(hh,18,@EVALDT) and dateadd(hh,19,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,18,@EVALDT) and dateadd(hh,19,@EVALDT) and mxRmTm > dateadd(hh,19,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,19,@EVALDT))
else 0 end as RmOcc_18pT_19pT

,
case
when datediff(mi,mnRmTm,dateadd(hh,19,@EVALDT)) > 0  and mxRmTm > dateadd(hh,20,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,19,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,19,@EVALDT) and dateadd(hh,20,@EVALDT) then datediff(mi,dateadd(hh,19,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,19,@EVALDT) and dateadd(hh,20,@EVALDT) and mxRmTm between dateadd(hh,19,@EVALDT) and dateadd(hh,20,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,19,@EVALDT) and dateadd(hh,20,@EVALDT) and mxRmTm > dateadd(hh,20,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,20,@EVALDT))
else 0 end as RmOcc_19pT_20pT

,
case
when datediff(mi,mnRmTm,dateadd(hh,20,@EVALDT)) > 0  and mxRmTm > dateadd(hh,21,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,20,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,20,@EVALDT) and dateadd(hh,21,@EVALDT) then datediff(mi,dateadd(hh,20,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,20,@EVALDT) and dateadd(hh,21,@EVALDT) and mxRmTm between dateadd(hh,20,@EVALDT) and dateadd(hh,21,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,20,@EVALDT) and dateadd(hh,21,@EVALDT) and mxRmTm > dateadd(hh,21,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,21,@EVALDT))
else 0 end as RmOcc_20pT_21pT

,
case
when datediff(mi,mnRmTm,dateadd(hh,21,@EVALDT)) > 0  and mxRmTm > dateadd(hh,22,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,21,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,21,@EVALDT) and dateadd(hh,22,@EVALDT) then datediff(mi,dateadd(hh,21,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,21,@EVALDT) and dateadd(hh,22,@EVALDT) and mxRmTm between dateadd(hh,21,@EVALDT) and dateadd(hh,22,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,21,@EVALDT) and dateadd(hh,22,@EVALDT) and mxRmTm > dateadd(hh,22,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,22,@EVALDT))
else 0 end as RmOcc_21pT_22pT

,
case
when datediff(mi,mnRmTm,dateadd(hh,22,@EVALDT)) > 0  and mxRmTm > dateadd(hh,23,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,22,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,22,@EVALDT) and dateadd(hh,23,@EVALDT) then datediff(mi,dateadd(hh,22,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,22,@EVALDT) and dateadd(hh,23,@EVALDT) and mxRmTm between dateadd(hh,22,@EVALDT) and dateadd(hh,23,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,22,@EVALDT) and dateadd(hh,23,@EVALDT) and mxRmTm > dateadd(hh,23,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,23,@EVALDT))
else 0 end as RmOcc_22pT_23pT,

 case when datediff(mi,mnRmTm,dateadd(hh,23,@EVALDT)) > 0  and mxRmTm > dateadd(hh,24,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,23,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,23,@EVALDT) and dateadd(hh,24,@EVALDT) then datediff(mi,dateadd(hh,23,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,23,@EVALDT) and dateadd(hh,24,@EVALDT) and mxRmTm between dateadd(hh,23,@EVALDT) and dateadd(hh,24,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,23,@EVALDT) and dateadd(hh,24,@EVALDT) and mxRmTm > dateadd(hh,24,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,24,@EVALDT))
else 0 end as RmOcc_23pT_24pT,

mnRmTm,mxRmTm,datepart(dw,@EVALDT) as DOW,
case when datepart(dw,mnRmTm) = 1 then 'Sun' when datepart(dw,mnRmTm) = 2 then 'Mon' when datepart(dw,mnRmTm) = 3 then 'Tues'
when datepart(dw,mnRmTm) = 4 then 'Weds' when datepart(dw,mnRmTm) = 5 then 'Thurs' when datepart(dw,mnRmTm) = 6 then 'Fri' when datepart(dw,mnRmTm) = 7 then 'Sat' end StartingDOW
,case when datepart(dw,mxRmTm) = 1 then 'Sun' when datepart(dw,mxRmTm) = 2 then 'Mon' when datepart(dw,mxRmTm) = 3 then 'Tues'
when datepart(dw,mxRmTm) = 4 then 'Weds' when datepart(dw,mxRmTm) = 5 then 'Thurs' when datepart(dw,mxRmTm) = 6 then 'Fri' when datepart(dw,mxRmTm) = 7 then 'Sat' end EndingDOW
--, * --use to see all times and data
 into #tempF
from (
Select c3.*, (select top 1 cc.ROOM_NAME from  clarity..clarity_rom cc where cc.ROOM_ID = c3.ROOM_ID) Room,
 datepart(d,mnRmTm) rmMnd,datepart(hh,mnRmTm) rmMnHr,
  datepart(d,mxRmTm) rmMxd,datepart(hh,mxRmTm) rmMxHr,
 fed.ACUITY_LEVEL_C esi,
fed.ADT_ARRIVAL_DTTM, fed.ED_DEPARTURE_DTTM, fed.ED_DISPOSITION_DTTM,fed.ED_DISPOSITION_C,
       datediff(minute, fed.ADT_ARRIVAL_DTTM,c3.mnRmTm) Arr2Rm,
	   datediff(mi, fed.ED_DISPOSITION_DTTM, fed.ED_DEPARTURE_DTTM) Disp2Dep

 from (select c2.PAT_ENC_CSN_ID ,room_id, min(Real_bed_time) mnRmTm, max(Real_bed_time) mxRmTm,
  datediff(mi, min(Real_bed_time),max(Real_bed_time)) DfRmTm

 from cte_2 c2  Group by c2.PAT_ENC_CSN_ID,room_id) c3
 join clarity..F_ED_ENCOUNTERS fed on c3.PAT_ENC_CSN_ID = fed.PAT_ENC_CSN_ID and
  datediff(d,fed.ADT_ARRIVAL_DTTM,@STDT) between '-1' and '2'
   --and  fed.ED_DEPARTURE_DTTM  between @EVALDT and @ENDDT
  ) ghg
 where  CAST(mxRmTm as DATE) > dateadd(d,0,@STDT) AND Room like @CareArea + '%'
 ;
--- select * from #tempF

with cte_wr as (select fed.pat_id, fed.pat_enc_csn_id,
coalesce(dee.ROOMED_DTTM,fed.ed_departure_dttm) rmd, fed.adt_arrival_dttm arr,fed.ed_departure_dttm dep


 from clarity..f_ed_encounters  fed
join clarity..dm_ED_ENC dee on fed.pat_enc_Csn_id = dee.pat_enc_Csn_id
where
 fed.first_emergency_department_id = '3050047' and (fed.adt_arrival_dttm < dateadd(hh,24,@EVALDT) and fed.ed_disposition_dttm > dateadd(hh,0,@EVALDT)))


Select
1 as RKRM,1 as 	DayRoomTm,	pat_enc_csn_id,'-WR' as Room, 1	rmMnd,1	rmMnHr,1 rmMxd,1 rmMxHr, 1 esi,'disp' as 	ed_disposition_c,
	arr mnRmTm,rmd	mxRmTm,	datepart(dw,@EVALDT) as DOW,
case when datepart(dw,rmd) = 1 then 'Sun' when datepart(dw,rmd) = 2 then 'Mon' when datepart(dw,rmd) = 3 then 'Tues'
when datepart(dw,rmd) = 4 then 'Weds' when datepart(dw,rmd) = 5 then 'Thurs' when datepart(dw,rmd) = 6 then 'Fri' when datepart(dw,rmd) = 7 then 'Sat' end StartingDOW
,case when datepart(dw,rmd) = 1 then 'Sun' when datepart(dw,rmd) = 2 then 'Mon' when datepart(dw,rmd) = 3 then 'Tues'
when datepart(dw,rmd) = 4 then 'Weds' when datepart(dw,rmd) = 5 then 'Thurs' when datepart(dw,rmd) = 6 then 'Fri'
when datepart(dw,rmd) = 7 then 'Sat' end EndingDOW,
InWr0a1a as RmOcc_MN_1aT, InWr1a2a as RmOcc_1aT_2aT, InWr2a3a as RmOcc_2aT_3aT,	InWr3a4a as RmOcc_3aT_4aT,
InWr4a5a as RmOcc_4aT_5T,InWr5a6a as RmOcc_5aT_6T,InWr6a7a as RmOcc_6aT_7aT, InWr7a8a as RmOcc_7aT_8aT,
InWr8a9a as RmOcc_8aT_9aT, InWr9a10a as RmOcc_9aT_10aT, InWr10a11a as RmOcc_10aT_11aT,	InWr11to12 as RmOcc_11aT_12pT,
InWr12p13p as RmOcc_12pT_13pT,InWr13p14p as RmOcc_13pT_14pT,InWr14p15p as RmOcc_14pT_15pT,InWr15p16p as RmOcc_15pT_16pT,
InWr16p17p as RmOcc_16pT_17pT,InWr17p18p as RmOcc_17pT_18pT,InWr18p19p as RmOcc_18pT_19pT,InWr19p20p as RmOcc_19pT_20pT,
InWr20p21p as RmOcc_20pT_21pT,InWr21p22p as RmOcc_21pT_22pT,InWr22p23p as RmOcc_22pT_23pT,InWr23p24p as RmOcc_23pT_24pT

into #WR
from (

select
case when arr < dateadd(hh,1,@EVALDT) and rmd > dateadd(hh,0,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1 else 0 end InWr0a1a,
case when arr < dateadd(hh,2,@EVALDT) and rmd > dateadd(hh,1,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1  else 0 end
 InWr1a2a,
case when arr < dateadd(hh,3,@EVALDT) and rmd > dateadd(hh,2,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1 else 0 end
 InWr2a3a,

case when arr < dateadd(hh,4,@EVALDT) and rmd > dateadd(hh,3,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1 else 0 end InWr3a4a,


case when arr < dateadd(hh,5,@EVALDT) and rmd > dateadd(hh,4,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1 else 0 end  InWr4a5a,

case when arr < dateadd(hh,6,@EVALDT) and rmd > dateadd(hh,5,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1 else 0 end
InWr5a6a,
case when arr < dateadd(hh,7,@EVALDT) and rmd > dateadd(hh,6,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1 else 0 end InWr6a7a,
case when arr < dateadd(hh,8,@EVALDT) and rmd > dateadd(hh,7,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1 else 0 end InWr7a8a,
case when arr < dateadd(hh,9,@EVALDT) and rmd > dateadd(hh,8,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1 else 0 end InWr8a9a,
case when arr < dateadd(hh,10,@EVALDT) and rmd > dateadd(hh,9,@EVALDT) and datediff(mi,arr,rmd) > '18'
 then 1 else 0 end InWr9a10a,
case when arr < dateadd(hh,11,@EVALDT) and rmd > dateadd(hh,10,@EVALDT) and datediff(mi,arr,rmd) > '18'
 then 1 else 0 end InWr10a11a,
case when arr < dateadd(hh,12,@EVALDT) and rmd > dateadd(hh,11,@EVALDT) and datediff(mi,arr,rmd) > '18'
 then 1 else 0 end  InWr11to12,


case when arr < dateadd(hh,13,@EVALDT) and rmd > dateadd(hh,12,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1 else 0 end InWr12p13p,

case when arr < dateadd(hh,14,@EVALDT) and rmd > dateadd(hh,13,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1 else 0 end InWr13p14p,
case when arr < dateadd(hh,15,@EVALDT) and rmd > dateadd(hh,14,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1 else 0 end InWr14p15p,
case when arr < dateadd(hh,16,@EVALDT) and rmd > dateadd(hh,15,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1 else 0 end InWr15p16p,
case when arr < dateadd(hh,17,@EVALDT) and rmd > dateadd(hh,16,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1 else 0 end InWr16p17p,
case when arr < dateadd(hh,18,@EVALDT) and rmd > dateadd(hh,17,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1 else 0 end InWr17p18p,
case when arr < dateadd(hh,19,@EVALDT) and rmd > dateadd(hh,18,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1 else 0 end InWr18p19p,
case when arr < dateadd(hh,20,@EVALDT) and rmd > dateadd(hh,19,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1 else 0 end InWr19p20p,
case when arr < dateadd(hh,21,@EVALDT) and rmd > dateadd(hh,20,@EVALDT) and datediff(mi,arr,rmd) > '18'
 then 1 else 0 end InWr20p21p,
case when arr < dateadd(hh,22,@EVALDT) and rmd > dateadd(hh,21,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1 else 0 end InWr21p22p,
case when arr < dateadd(hh,23,@EVALDT) and rmd > dateadd(hh,22,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1 else 0 end InWr22p23p,
case when arr < dateadd(hh,24,@EVALDT) and rmd > dateadd(hh,23,@EVALDT) and datediff(mi,arr,rmd) > '18'
 then 1 else 0 end InWr23p24p,

*
 from cte_wr

 ) wrr ;


select
case when Rmm IN('Y33A','Y33B','Y33C','Y33D','Y33E','Y33F','Y33G') then 'Y33s' else Rmm end as Room
,* from (
select
RKRM,	DayRoomTm,	pat_enc_csn_id,	Room as Rmm,	rmMnd	,rmMnHr,	rmMxd,	rmMxHr,	esi,	ed_disposition_c,	mnRmTm	,mxRmTm,	DOW,	StartingDOW,	EndingDOW,	RmOcc_MN_1aT,	RmOcc_1aT_2aT,	RmOcc_2aT_3aT	,RmOcc_3aT_4aT,	RmOcc_4aT_5T	,RmOcc_5aT_6T	,RmOcc_6aT_7aT	,RmOcc_7aT_8aT	,RmOcc_8aT_9aT,	RmOcc_9aT_10aT,	RmOcc_10aT_11aT,	RmOcc_11aT_12pT	,RmOcc_12pT_13pT,	RmOcc_13pT_14pT	,RmOcc_14pT_15pT,	RmOcc_15pT_16pT,	RmOcc_16pT_17pT,	RmOcc_17pT_18pT,	RmOcc_18pT_19pT,	RmOcc_19pT_20pT,	RmOcc_20pT_21pT,	RmOcc_21pT_22pT	,RmOcc_22pT_23pT	,RmOcc_23pT_24pT
 from #tempF tf2
union
select * from #WR) CC

----- File: APP_Monthly_Patient_Metric_Monthly_by Day.rdl -----
Select Mid_name,EDsite,yyear,mmonth,dday,count(csn) patients,avg(ESI *1.0) ESIavg from (
select cast(esi as int) ESI,yyear,mmonth,dday, csn,EDsite,
coalesce(keymid_name,'other') Mid_Name

 from (
select coalesce(fed.ACUITY_LEVEL_C,'4') esi,fed.ADT_ARRIVAL_DTTM,dee.ROOMED_DTTM,dee.TRIAGE_END_DTTM,
datepart(yy,coalesce(dee.roomed_dttm,fed.adt_arrival_dttm)) yyear,
datepart(mm,fed.adt_arrival_date) mmonth,datepart(dd,fed.adt_arrival_dttm) dday,
fed.PAT_ENC_CSN_ID csn,fed.pat_id, fed.ED_DISPOSITION_C,dee.KEY_MIDLEVEL_ID,
case
 when fed.FIRST_EMERGENCY_DEPARTMENT_ID like '3050047' then 'TC'
 when fed.FIRST_EMERGENCY_DEPARTMENT_ID like '3050038' then 'EC'
  when fed.FIRST_EMERGENCY_DEPARTMENT_ID like '3050218' then 'JC'
   --when fed.FIRST_EMERGENCY_DEPARTMENT_ID like '3070021' then 'CHH'
    end as EDsite,
(Select top 1 prov_name from clarity_SER cs where cs.PROV_ID = KEY_MIDLEVEL_ID) KeyMid_name
 from f_ed_encounters fed
join dm_ed_enc dee on dee.pat_enc_Csn_id = fed.PAT_ENC_CSN_ID

where fed.ADT_ARRIVAL_DATE between @Start and @End and fed.FIRST_EMERGENCY_DEPARTMENT_ID in('3050047','3050038','3050218') and key_resident_id is null
) PP where KEY_MIDLEVEL_ID is not null
) QQ group by Mid_name,EDsite,yyear,mmonth,dday

----- File: Delinquent_Charts_4_to_14_day_ReportEM22L.rdl -----
with cte_main as (
select  csn1,cast(Last_Update_TM as varchar(35)) UPD_TM,not_signed,USN,'Possible Deficiency' as NotComplete, NotCompleted,no_MDM,no_HPI,no_exam,no_attest,no_proc_attest,UCL_Filed,ucl2,ucl,
cast(ADT_ARRIVAL_DTTM as varchar(35)) ARR_TM,DISPO,ED_Site,First_Att,Attd_long,mrn,coalesce(mEMAIL2L,'NA') midlevel,
CASE
when EMAIL2L like 'BRENDAN GERARD.Hart@TUHS.TEMPLE.EDU' then 'BRENDAN.Hart@TUHS.TEMPLE.EDU'
when EMAIL2L like 'ARI B.SCHWELL@TUHS.TEMPLE.EDU' then 'ARI.SCHWELL@TUHS.TEMPLE.EDU'
when EMAIL2L like 'BENJAMIN H.Slovis@TUHS.TEMPLE.EDU' then 'BENJAMIN.Slovis@TUHS.TEMPLE.EDU'
when EMAIL2L like 'ELIZABETH A.SEIBERT@TUHS.TEMPLE.EDU' then 'ELIZABETH.SEIBERT@TUHS.TEMPLE.EDU'
when EMAIL2L like 'PAMELA D.BANNON@TUHS.TEMPLE.EDU' then 'PAMELA.BANNON@TUHS.TEMPLE.EDU'

when len(coalesce(mEMAIL2L,'NA')) > 5 and COALESCE(no_attest,'0') = '0' then mEMAIL2L
when len(coalesce(mEMAIL2L,'NA')) > 5 and First_Att = 'NA' then mEMAIL2L
when len(coalesce(mEMAIL2L,'NA')) > 5 and COALESCE(no_attest,'0') = '1' then EMAIL2L
else (Case when EMAIL2L is null then 'WAYNE.SATZ@TUHS.TEMPLE.EDU' else EMAIL2L end)  end as EMAILL ,APP,sflag
from (
select 'csn-' + cast(csn as varchar(12)) csn1,Last_Update_TM,
COALESCE(UCL,'0') UCL,
COALESCE(not_signed,'0') not_signed,USN,
COALESCE(NotCompleted,'0') NotCompleted,
COALESCE(no_MDM,'0') no_MDM,
COALESCE(no_HPI,'0') no_HPI,
COALESCE(no_exam,'0') no_exam,
COALESCE(no_attest,'0') no_attest,
COALESCE(no_proc_attest,'0') no_proc_attest,
COALESCE(UCL_Filed,'0') UCL_Filed,ucl2,
ADT_ARRIVAL_DTTM,DISPO,
case when FIRST_EMERGENCY_DEPARTMENT_ID = '3050047' then 'TC'
when FIRST_EMERGENCY_DEPARTMENT_ID = '3050038' then 'EC'
when FIRST_EMERGENCY_DEPARTMENT_ID = '3050218' then 'JC'  end ED_Site,
First_Att,Attd_long,pMRN,lnameD,	FirstN	,mrn,midlevel,sflag,
(case when left(FirstN,4) like '%RITA%' then 'Rita' else FirstN  end) + '.' + Case when left(lnameD, 4) like 'Del%' then 'DelPortal'
when left(lnameD, 4) like 'CHAI%' then 'Arnold'
when left(lnameD, 4) like 'FRIE%' then 'Friend2'
when left(lnameD, 4) like 'MURP%' then 'Murphy2'
when left(lnameD, 4) like 'MEND%' then 'Mendez2'
when left(lnameD, 4) like 'SLOV%' then 'Slovis'
when left(lnameD, 4) like 'ARTH%' then 'Arthur'
when left(lnameD, 4) like 'HART%' then 'Hart'
when left(lnameD, 4) like 'BECK%' then 'Becker2'
 else lnameD end  + '@TUHS.TEMPLE.EDU'   as EMAIL2L,

 mFirstN + '.' + Case when left(mlnameD, 4) like 'Del%' then 'DelPortal'
when left(mlnameD, 4) like 'CHAI%' then 'Arnold'
 else mlnameD end  + '@TUHS.TEMPLE.EDU'   as mEMAIL2L,APP
 from (
select ww.csn,Last_Update_TM,UCL,not_signed,NotCompleted,no_MDM,no_HPI,no_exam,no_attest,no_proc_attest,


coalesce(not_signed,no_MDM,no_HPI,no_exam,no_attest,no_proc_attest


) sflag, --null is good exc for ucl so made it inverse



(select top 1 UNSIGNED_YN
  from hno_info  where pat_enc_csn_id = csn and ip_note_type_c = '19' order by NOTE_ID desc) USN,ucl2,

UCL_Filed,ADT_ARRIVAL_DTTM,
case when ED_DISPOSITION_C = '1' then 'DC'
when ED_DISPOSITION_C = '2' then 'TRN'
when ED_DISPOSITION_C = '3' then 'ADM'
when ED_DISPOSITION_C = '4' then 'AMA'
when ED_DISPOSITION_C = '8' then 'EXP'
when ED_DISPOSITION_C = '10' then 'OBS'
when ED_DISPOSITION_C = '20' then 'CRC'
else 'OTH' end DISPO,
FIRST_EMERGENCY_DEPARTMENT_ID,COALESCE(First_Att,'NA') First_Att,COALESCE(Attd_long,'NA') Attd_long,pMRN,midlevel,midlevel as APP,
                CASE
                    WHEN LEN(First_Att) > 2 THEN REPLACE(REPLACE(LEFT(First_Att, CHARINDEX(' ', First_Att)), ',', ''), ' ', '')
                    ELSE 'SATZ'
                END AS lnameD,
                CASE
                    WHEN LEN(midlevel) > 2 THEN REPLACE(REPLACE(LEFT(midlevel, CHARINDEX(' ', midlevel)), ',', ''), ' ', '')
                    ELSE 'SATZ'
                END AS mlnameD,
                CASE
                    WHEN CHARINDEX(',', First_Att) > 0 THEN LTRIM(SUBSTRING(First_Att, CHARINDEX(',', First_Att) + 1, LEN(First_Att)))
                    ELSE First_Att
                END AS FirstN,
                CASE
                    WHEN CHARINDEX(',', midlevel) > 0 THEN LTRIM(SUBSTRING(midlevel, CHARINDEX(',', midlevel) + 1, LEN(midlevel)))
                    ELSE midlevel
                END AS mFirstN,
 pat_mrn_ID mrn from (
SELECT
    hh.csn,
   -- MAX(hh.msval) AS msval,
    MAX(hh.Last_Update_TM) AS Last_Update_TM,
        MAX(CASE WHEN hh.metric_id = '88024' THEN hh.msval END) AS UCL,
    MAX(CASE WHEN hh.metric_id = '160649365' THEN hh.msval END) AS not_signed,
    MAX(CASE WHEN hh.metric_id = '160649366' THEN hh.msval END) AS NotCompleted,
    MAX(CASE WHEN hh.metric_id = '160649367' THEN hh.msval END) AS no_MDM,
    MAX(CASE WHEN hh.metric_id = '160649368' THEN hh.msval END) AS no_HPI,
    MAX(CASE WHEN hh.metric_id = '160649369' THEN hh.msval END) AS no_exam,
    MAX(CASE WHEN hh.metric_id = '160659361' THEN hh.msval END) AS no_attest,
    MAX(CASE WHEN hh.metric_id = '160659461' THEN hh.msval END) AS no_proc_attest,
    MAX(CASE WHEN hh.metric_id = '160684249' THEN hh.msval END) AS UCL_Filed,
    MAX(fed.ADT_ARRIVAL_DTTM) AS ADT_ARRIVAL_DTTM,
    MAX(fed.ED_DISPOSITION_C) AS ED_DISPOSITION_C,
    MAX(fed.FIRST_EMERGENCY_DEPARTMENT_ID) AS FIRST_EMERGENCY_DEPARTMENT_ID,
    MAX(cs_att_first.prov_name) AS First_Att,
    MAX(cs_attd_long.prov_name) AS Attd_long,
	MAX(cs_mid.prov_name) AS Midlevel,
	 fed.pat_id pMRN,max(ccucl) ucl2
FROM (
SELECT FIRST_INCLUDE_DTTM,last_update_dttm,rdm.metrics_id metric_id,rdm.METRIC_STRING_VALUE msval,rdm.line line2,rdm.METRIC_LAST_UPD_TM Last_Update_TM,
	rdata.record_id,rmem.line line1,rdata.NETWORKED_ID pidr, rdata.RECORD_CREATION_DT contact_date,networked_CSN csn,



	(select top 1 proc_code1 from (
Select EPT_CSN UCSN
 ,(select top 1 cee.proc_code FROM clarity_EAP cee where cee.proc_id = ucl.procedure_id order by ucl_id desc) proc_code1
   FROM CLARITY_UCL UCL where ucl.EPT_CSN = networked_csn and
    UCL.procedure_id in ('23748','23750','23732','23734','23736','23738','23740','76396','99999','23578') and UCL.Department_id in('3050218','3050047','3050038')

	 ) pc ) ccucl

   FROM REG_DATA_MEMBERSHP rmem INNER JOIN REGISTRY_DATA_INFO rdata
    ON rmem.RECORD_ID=rdata.RECORD_ID
	left outer join REG_DATA_METRICS rdm on rdata.record_id = rdm.RECORD_ID
	 WHERE rmem.REGISTRY_STATUS_C=1
	and REGISTRY_ID in(100382) and  rdata.RECORD_CREATION_DT between Dateadd(d,-14,getdate()) and Dateadd(d,-4,getdate())
	and metrics_ID in(49364,160649364,49370,82080,88001,88024,160649365,160649366,160649367,160649368,160649369,160659361,160659461,160684249,160688023)

	) hh
	join f_ed_encounters fed on fed.PAT_ENC_CSN_ID = csn
	left outer join DM_ED_ENC dee on dee.pat_enc_Csn_id = csn

LEFT JOIN clarity_ser cs_att_first ON cs_att_first.prov_id = fed.FIRST_ED_ATTEND_PROV_ID
LEFT JOIN clarity_ser cs_attd_long ON cs_attd_long.prov_id = fed.LONGEST_ED_ATTEND_PROV_ID
LEFT JOIN clarity_ser cs_mid ON cs_mid.prov_id = dee.KEY_MIDLEVEL_ID
where fed.FIRST_EMERGENCY_DEPARTMENT_ID in ('3050047','3050038','3050218')  and  fed.ED_DISPOSITION_C not in ('6','7') group by hh.csn,fed.pat_id
) WW join patient pat on pat.pat_id = pMRN
) NN where sflag is not null or ucl2 is null or UCL_Filed = '0'
) KKF

 where
 (ucl2 is null and UCL_Filed = 0) or (
 (case when len(coalesce(mEMAIL2L,'NA')) > 5 and no_MDM = '1' and not_signed ='0' and no_exam = '0' and no_attest = '0' then 1 else
(case when no_MDM = '1'  and not_signed ='0' and no_exam = '0' and no_attest = '0' and no_proc_attest = '0' then 1 else
 (case when coalesce(First_Att,mEMAIL2L,'NA' ) = 'NA' then 1 else (case when NotCompleted = '0' and no_attest = '2' then 0 else
 (case when NotCompleted = '0' then 1 else (case when not_signed ='1' and USN is NULL and no_MDM = '0'  and no_exam = '0' and no_attest = '0' and no_proc_attest = '0'
 then 1 else 0 end) end) end
 ) end) end) end  = 0)
 )

 -- and (First_Att like '%deangel%' or First_Att like '%satz%' or First_Att like '%king%' or First_Att like '%labor%' or First_Att like '%wald%' or First_Att like '%Allan%' or First_Att like '%schwell%')
 ),
 CTE_EMAIL as (
 select emaill EML from CTE_main cm group by emaill
 )
 ,CTE_MID as (
  select
  case when midlevel like '%Seibert%' then 'ELIZABETH.SEIBERT@TUHS.TEMPLE.EDU'
  else  midlevel end EML from CTE_main cmm where midlevel not like 'NA' group by midlevel
 ),
 cte_emal as (

    SELECT '1' AS EML,
           (
               SELECT EML + ';'
               FROM (
                   SELECT EML FROM CTE_EMAIL
                   UNION
                   SELECT EML FROM CTE_MID
               ) AS SubQuery
               FOR XML PATH('')
           ) AS emlData

 )

 select *, (select top 1 emlData from cte_emal cme) EMLALL
 from cte_main cmm where ARR_TM < dateadd(d,-3,getdate()) and First_Att not like 'NA'



----- File: Medical and PA Student Shift4_24.rdl -----
select ARS.MS4 as MedStudName,ARS.PA_MS4,ARS.pts,ARS.yyy,mmm,ddd,NShft,RKa,Campus, CASE when EMAIL2L is null then 'WAYNE.SATZ@TUHS.TEMPLE.EDU' else EMAIL2L end as EMAILL
from (
select MS4,PA_MS4,pts,yyy,mmm,ddd,NShft,RKa,case when TC > EC and TC > JC then 'Temple Campus' when EC > TC and EC > JC then 'Episcopal Campus'
when JC > TC and JC > EC then 'Jeanes Campus' else 'Other' end as Campus,
FirstN + '.' + Case when left(lnameD, 4) like 'Del%' then 'DelPortal'
when left(lnameD, 4) like 'CHAI%' then 'Arnold'
when left(lnameD, 4) like 'FRIE%' then 'Friend2'
when left(lnameD, 4) like 'MURP%' then 'Murphy2'
when left(lnameD, 4) like 'MEND%' then 'Mendez2'
when left(lnameD, 4) like 'BECK%' then 'Becker2'
 else lnameD end  + '@TUHS.TEMPLE.EDU'   as EMAIL2L
 from (
----

select *,
REPLACE(REPLACE(left(Case when LEN(First_Att) >2 then First_Att else 'SATZ' end, CHARINDEX(' ', Case when LEN(First_Att) >2 then First_Att else 'SATZZ' end)),',',''),' ','') as lnameD,
--case when (ltrim(substring(First_Att,CHARINDEX(',',First_Att) + 1,len(First_Att)))) like '% %' then 1 else 0 end as spp,
case when (ltrim(substring(First_Att,CHARINDEX(',',First_Att) + 1,len(First_Att)))) like '% %' then (replace(left(replace(Ltrim(substring(First_Att,CHARINDEX(',',First_Att) + 1,len(First_Att))),' ','#'),charindex('#',replace(Ltrim(substring(First_Att,CHARINDEX(',',First_Att) + 1,len(First_Att))),' ','#'))),'#','')) else (ltrim(substring(First_Att,CHARINDEX(',',First_Att) + 1,len(First_Att)))) end as FirstN,
 --ltrim(substring(First_Att,CHARINDEX(',',First_Att) + 1,len(First_Att))) ff,
 replace(left(replace(Ltrim(substring(First_Att,CHARINDEX(',',First_Att) + 1,len(First_Att))),' ','#'),charindex('#',replace(Ltrim(substring(First_Att,CHARINDEX(',',First_Att) + 1,len(First_Att))),' ','#'))),'#','') ffe,
ROW_NUMBER() OVER (PARTITION BY MS4 ORDER BY pts desc) RKa
from (


select MS4,PA_MS4,count(csn) pts,First_Att,yyy,mmm,ddd,NShft,APP, --mm5
sum(case when EDsite = 'TC' then 1 else 0 end) as TC,
 sum(case when EDsite = 'EC' then 1 else 0 end) as EC,
 sum(case when EDsite = 'JC' then 1 else 0 end) as JC
from (
Select MS4,PA_MS4,First_Att,yyy,mmm,ddd,NShft,csn,EDsite,PAteach2 APP from (  --mm4a
select
MS4,csn,EDsite,datepart(yy,datet) yyy,datepart(mm,datet) mmm,datepart(dd,datet) ddd,PAteach2,
case when MS4 in ('Guberman, Erica','Gilbert, Laura','Wilmeth, Emma','Amato, Tess', 'Padhiar, Roshni', 'Castro, Noel', 'Berrios, Alexis', 'Palmer, Dominic',
 'Occean, Nahomie', 'Tarley, Prosper', 'Freeland, Corrine', 'Roberge, Alexa','Castillo Reyes, Lauren','Kaur, Prabhjot','Martin, Claire', 'Alafriz, Lorenzo',
 'Drialo, Charli','Janneh, Zarah','Mavlyanova, Nazira', 'Sterling, Logan', 'Patti, Danielle', 'Shields, Emily', 'Dereje, Melat', 'Petrasek, Olivia', 'Selleck, Tara',
  'Goldberger, Blima', 'Lee, Amy', 'Ferrari, Hannah', 'Joseph, Sylvia', 'Lee, Heji', 'Cheung, Tammy', 'Joseph, EmmaLeigh')
then 'PA' when MS4 like 'Henderson, Marshen%' then 'PA' else 'MS4' end as PA_MS4,
(SELECT top 1 prov_NAME from CLARITY_SER ce where ce.prov_ID = (
case when MS4 in ('Guberman, Erica','Gilbert, Laura','Wilmeth, Emma','Amato, Tess', 'Padhiar, Roshni', 'Castro, Noel', 'Berrios, Alexis', 'Palmer, Dominic', 'Occean, Nahomie', 'Tarley, Prosper', 'Freeland, Corrine', 'Roberge, Alexa','Castillo Reyes, Lauren','Kaur, Prabhjot','Martin, Claire', 'Alafriz, Lorenzo','Drialo, Charli','Janneh, Zarah','Mavlyanova, Nazira', 'Sterling, Logan', 'Patti, Danielle', 'Shields, Emily', 'Dereje, Melat', 'Petrasek, Olivia', 'Selleck, Tara', 'Goldberger, Blima', 'Lee, Amy', 'Ferrari, Hannah', 'Joseph, Sylvia', 'Lee, Heji', 'Cheung, Tammy', 'Joseph, EmmaLeigh')

AND PATeach is NOT null then PATeach2  when MS4 like 'Henderson, Marshen%' AND PATeach is NOT null then PATeach2  else KeyAtt end)) as First_ATT,
case when datepart(hh,datet) between '0' and '5' then 'NS' else 'NL' end as NShft
 from (

 select * from ( --this where ? sent to Schwell
select (SELECT top 1 NAME from CLARITY_EMP ce where ce.USER_ID = (SELECT top 1 TT_USER_ID from  [Clarity].[dbo].TRTTEAM_AUDIT WHERE   TRTTEAM_AUDIT.PAT_ENC_CSN_ID = fed.PAT_ENC_CSN_ID AND TT_ROLE_C in ('15','160455','160454')))
 as MS4, fed.PAT_ENC_CSN_ID csn,case when first_emergency_department_id = '3050047' then 'TC' when first_emergency_department_id = '3050038' then 'EC'
 when first_emergency_department_id = '3050218' then 'JC' else 'Oth' END as EDSITE,
 COALESCE(KEY_ATND_PROV_ID,FIRST_ED_ATTEND_PROV_ID) KeyAtt,
 Key_midlevel_id PAteach2, (select ROOMED_DTTM from dm_ed_enc dee where dee.PAT_ENC_CSN_ID=fed.pat_enc_csn_id) datet,
  Case when Key_midlevel_id in (310266,306608,1002476,401974,403501,332215,1002477,1002478,1016300,309901,304350,408025,401794,401901,403474,100345) then 'KEY_PA' end as PATeach,   ADT_ARRIVAL_DATE arr
 from f_ed_encounters fed left outer join dm_ed_enc dee on  dee.pat_enc_Csn_id =fed.PAT_ENC_CSN_ID where dee.ROOMED_DTTM
between dateadd(hh,-1,cast(cast(dateadd(d,-2,getdate()) AS date) as datetime))
and dateadd(hh,-2,cast(cast(getdate() AS date) as datetime))
and first_emergency_department_id in('3050047','3050038','3050218') and ED_DISPOSITION_C  not in ('5','6','7')
) mf where MS4 is not null


) MM4
) MM4a
) MM5 group by  MS4,PA_MS4,First_Att,yyy,mmm,ddd,NShft,APP


) JJ
) JJa where (RKa = 1 or pts > 1 or JC > 0 or EC > 0 or APP is not null) and (case when (ddd = datepart(dd,getdate()) -1) or (Nshft like 'NS') then 1 else (
case when
 mmm in('1','3','5','7','8','10','12') and
ddd in('31') AND  datepart(d,getdate()) = 1
then 1 else (case when
 mmm in('4','6','9','11') and ddd in('30') AND  datepart(d,getdate()) = 1
then 1 else (case when
 mmm in('2') and
ddd in('28','29') AND  datepart(d,getdate()) = 1
then 1 else 0 end) end) end
) end = 1)
) ARS

----- File: CT_CalciumScore25.rdl -----
if object_id('tempdb..#ctscr') is not null
drop table #ctscr;
with cte_ctscr as (
SELECT GG.PAT_ENC_CSN_ID,gg.PAT_ID,gg.ORDER_INST,gg.display_name,location,
   'Total Score: ' +  SUBSTRING(
        CALCIUM_CT_READ,
        CHARINDEX('total calcium score ', CALCIUM_CT_READ) + LEN('total calcium score '),
        CHARINDEX('%', CALCIUM_CT_READ) - CHARINDEX('total calcium score ,', CALCIUM_CT_READ) - LEN('total calcium score ')
    ) AS Ca_CT_extracted_text

FROM
(
select

 ( select ori.narrative + ', ' as 'data()'
    from ORDER_NARRATIVE ori
	where ori.ORDER_PROC_ID = jj.order_proc_id
	   for xml path('') ) as CALCIUM_CT_READ,jj.order_proc_id,jj.ORDER_INST,
	   	(Select (Select top 1 department_name from clarity_dep cd where cd.DEPARTMENT_ID = pe.department_id) site from pat_enc pe where pe.PAT_ENC_CSN_ID = jj.PAT_ENC_CSN_ID) Location,
	   jj.pat_id,jj.PAT_ENC_CSN_ID,jj.DISPLAY_NAME
	   from (
	   select * from order_proc where proc_id = '99888' and RADIOLOGY_STATUS_C = '99' and order_class_c = '44'
and order_inst > '1/1/2018'
) JJ
) GG where
CHARINDEX('total calcium score ', CALCIUM_CT_READ) > 0 AND
    CHARINDEX('%', CALCIUM_CT_READ) > 0
	)
select * into #ctscr from cte_ctscr ;

select ctt.*,datepart(mm,order_inst) Order_Month, datediff(yy,BIRTH_DATE,order_inst) age,case when sex_c = '1'
then 'female' when sex_c = '2' then 'male' else 'oth' end as gender,pat.PAT_MRN_ID MRN,pat.PAT_NAME,
       replace(replace(replace(replace(left(ca_ct_extracted_text,CHARINDEX('%', CA_CT_extracted_text)),'  ',' '),'  ',' '),'2. ',' '),'3. ',' ') Scores ,

  (select        top (1) ip_flwsht_meas_2.meas_value
from            clarity..pat_enc as pat_enc_3 right outer join
    clarity..ip_flwsht_rec as ip_flwsht_rec_2 on pat_enc_3.inpatient_data_id = ip_flwsht_rec_2.inpatient_data_id right outer join
   clarity..ip_flwsht_meas as ip_flwsht_meas_2 on ip_flwsht_rec_2.fsd_id = ip_flwsht_meas_2.fsd_id
   where        (pat_enc_3.pat_id = ctt.pat_id) and (ip_flwsht_meas_2.flo_meas_id = '2101708001') and (ip_flwsht_meas_2.meas_value is not null)
   order by ip_flwsht_meas_2.recorded_time desc) as Emp_Union
from #ctscr ctt left outer join patient pat on ctt.PAT_ID = pat.pat_id
where order_inst between @startdt and @enddt

----- File: ED_LWOT_CMS.rdl -----
Select ED_Site,Count(Encounters) Patients_Presented, Sum(case when DispC in('6','7') then 1 Else 0 end) as LWOT_No_Provider
from (
select
case when fed.first_emergency_department_ID like '3050047' then 'TUH-ED' when

fed.first_emergency_department_ID like '3050038' then 'EH-ED' when

fed.first_emergency_department_ID like '3050218' then 'JH-ED' when fed.first_emergency_department_ID like '3070021' then 'CHH-ED'

else 'oth' end as ED_Site,

case when fed.ED_DISPOSITION_C in('3','10') then 'adm' when fed.ED_DISPOSITION_C in('1')  then 'DC'

when fed.ED_DISPOSITION_C in('2') then 'Transfer' when fed.ED_DISPOSITION_C in('4') then 'AMA'
when fed.ED_DISPOSITION_C in('6') then 'LWBS_Before_Triage'
when fed.ED_DISPOSITION_C in('7') then 'LWBS_AT_No_Provider'
when fed.ED_DISPOSITION_C in('5') then 'LWCT'
when fed.ED_DISPOSITION_C in('8') then 'Expired' else 'Other' end Dispo,
fed.PAT_ENC_CSN_ID Encounters,fed.ED_DISPOSITION_C DispC,fed.FIRST_EMERGENCY_DEPARTMENT_ID,fed.ADT_ARRIVAL_DATE
 from F_ED_ENCOUNTERS fed where
fed.ADT_ARRIVAL_DATE between @start_date and @end_date
) GG where ED_Site not like 'oth'
Group by ED_Site

----- File: Nephology_PD_Patients_Last_Month.rdl -----
Declare @start as datetime = CONVERT(varchar, DATEADD(mm, DATEDIFF(m,0,GETDATE())-1,0) ,106) ; --beginning of last month
Declare @end as datetime =  CONVERT(varchar,dateadd(d,-(day(getdate())),getdate()),106);
if object_id('tempdb..#allPD') is not null
   drop table #allPD;
select * into #allPD from (
select *,
  REPLACE((SELECT DX_NAME + ', ' AS 'data()'
 FROM            dbo.PAT_ENC_DX INNER JOIN
  PAT_ENC AS JJ ON dbo.PAT_ENC_DX.PAT_ENC_CSN_ID = JJ.PAT_ENC_CSN_ID INNER JOIN
CLARITY_EDG ON dbo.PAT_ENC_DX.DX_ID = dbo.CLARITY_EDG.DX_ID
WHERE        (JJ.PAT_ENC_CSN_ID = CSN)
FOR XML PATH('')),'<','<') as DXlist
from (
select peh.pat_enc_csn_id csn from pat_enc_hsp peh
join order_proc op on peh.pat_enc_Csn_id = op.pat_enc_Csn_id
where HOSP_ADMSN_TIME between @start and @end and
op.proc_id in (
165746,165750,41215,291,98409,80967,32098,27284,27302,65300,112578,65571,15073)
group by peh.pat_enc_csn_id
UNION

select peh.pat_enc_csn_id csn from pat_enc_hsp peh
join pat_enc_dx ped on ped.pat_enc_Csn_id = peh.pat_enc_Csn_id

where HOSP_ADMSN_TIME between  @start and @end and
ped.dx_id in ((select DX_ID from clarity_edg ce where ce.dx_name like '%perit%dial%'
--or CURRENT_ICD10_LIST in('N18.5','N18.9','T80.90XA','T80.89XA','T80.89XD','T80.89XS','T82.868A','Z99.2','Z98.890')
  ))
group by peh.pat_enc_csn_id
) PD
)PD2  ;

select apd.*,pat.PAT_MRN_ID MRN,peh.HOSP_ADMSN_TIME,
pat.birth_date DOB,datediff(yy,pat.BIRTH_DATE,contact_date) Age,

(Select top 1 name from  ZC_SEX AS z_sex
 where  z_sex.RCPT_MEM_SEX_C = pat.SEX_C) gender,
  (select department_name from  clarity_dep cd where cd.department_id = peh.department_id) dep1,

 (select top 1 zps.name from ZC_PAT_SERVICE ZPS where  peh.HOSP_SERV_C = zps.HOSP_SERV_C ) hosp_serv_nm
 from #allPD apd join
 pat_enc_hsp peh on peh.PAT_ENC_CSN_ID = csn
 join patient pat on pat.pat_id = peh.pat_id

----- File: IR_Trauma_ED1.rdl -----
with cte_fed as (
select fed.pat_enc_csn_id csna, fed.pat_id pid,adt_arrival_dttm arrtm,ED_DISPOSITION_DTTM,ED_Departure_dttm deptm,ed_disposition_C from f_ed_encounters fed
where fed.FIRST_EMERGENCY_DEPARTMENT_ID = '3050047' and  adt_arrival_dttm between @startdt and @enddt)
,
cte_ir as (
select * from (
select pat_enc_Csn_id csno, order_inst,proc_start_time,description study,
ROW_NUMBER() OVER (PARTITION BY pat_enc_Csn_id,proc_id ORDER BY order_proc_id )as RK
 from order_proc where order_type_c = 5 and DESCRIPTION like 'IR%' and proc_start_time is not null and order_inst between @startdt and @enddt
 ) IR where RK = 1
)
----------------

select *,datepart(yy,arrtm) yyear,datepart(mm,arrtm) mmonth
,(select top 1 pat_mrn_id from patient pat where
pat.pat_id = pid
) as MRN,
datediff(mi,TraumaFlo,proc_start_time) Tra2IRStarttime,
datediff(mi,order_inst,proc_start_time)  Ord2IRStarttime
 from (
select *,
					  (select        top (1) ip_flwsht_meas_2.recorded_time
	from      pat_enc as pat_enc_3 right outer join
		ip_flwsht_rec as ip_flwsht_rec_2 on pat_enc_3.inpatient_data_id = ip_flwsht_rec_2.inpatient_data_id right outer join
	   ip_flwsht_meas as ip_flwsht_meas_2 on ip_flwsht_rec_2.fsd_id = ip_flwsht_meas_2.fsd_id
	   where        (pat_enc_3.pat_enc_csn_id = csna) and (ip_flwsht_meas_2.flo_meas_id  = '1601100042') and (ip_flwsht_meas_2.meas_value is not null)
	   order by ip_flwsht_meas_2.recorded_time desc
	   ) as TraumaFlo

					 from cte_fed cf left outer join cte_ir ci on cf.csna = ci.csno
) tra  where TraumaFlo  is not null and study is not null and order_inst between arrtm and deptm

----- File: ED_WR_Patient_Intersections_3.rdl -----
WITH PatientEncounters AS (
    SELECT
        fed.PAT_ENC_CSN_ID,
        fed.PAT_ID,
        fed.adt_Arrival_dttm,
        dee.roomed_dttm,
        fed.ED_DEPARTURE_DTTM,
        fed.FIRST_EMERGENCY_DEPARTMENT_ID AS Enc_ED,
        DATEADD(HOUR, -12, fed.adt_Arrival_dttm) AS Lookback_Time,
        COALESCE(dee.roomed_dttm, fed.ED_DEPARTURE_DTTM) AS End_Time
    FROM
        f_ed_encounters fed
    JOIN
        dm_ed_enc dee ON dee.pat_enc_Csn_id = fed.pat_enc_Csn_id
    WHERE
        fed.PAT_ID = (select top 1 pat_id from patient pat where pat.pat_id = fed.pat_id and pat.pat_mrn_id = @MRN)
        AND fed.adt_Arrival_dttm between @SearchStart and @SearchEnd
)


Select ID_Find.*, pat.pat_mrn_id, pat.PAT_NAME, pat.HOME_PHONE, pat.BIRTH_DATE, pat.ADD_LINE_1 + ', ' + pat.ADD_LINE_2 as Address,
(Select top 1 prov_name from clarity_ser cs where cs.prov_id = pat.CUR_PCP_PROV_ID) PCP from (
SELECT
    pe.PAT_ENC_CSN_ID AS Target_Enc_CSN_ID,
    pe.PAT_ID AS Target_PAT_ID,
	pe. Enc_ED,
    pe.adt_Arrival_dttm AS Target_Arrival,
    pe.roomed_dttm AS Target_Roomed,
    pe.ED_DEPARTURE_DTTM AS Target_Departure,
    fed.PAT_ENC_CSN_ID AS Overlap_Enc_CSN_ID,
    fed.PAT_ID AS Overlap_PAT_ID,
    fed.adt_Arrival_dttm AS Overlap_Arrival,
    fed.ed_disposition_c AS Overlap_Disposition,
    fed.ED_DEPARTURE_DTTM AS Overlap_Departure,
    dee.ROOMED_DTTM AS Overlap_Roomed
FROM
    PatientEncounters pe
JOIN f_ed_encounters fed ON 1 = 1 --pe.PAT_ID = fed.PAT_ID
JOIN    dm_ed_enc dee ON dee.pat_enc_Csn_id = fed.pat_enc_Csn_id
WHERE
    -- Only consider encounters at the same department as the target encounter
    pe.Enc_ED = fed.FIRST_EMERGENCY_DEPARTMENT_ID

    -- Exclude the target encounter itself
    --AND
	--fed.PAT_ENC_CSN_ID <> pe.PAT_ENC_CSN_ID

    -- Define Overlap Conditions using COALESCE for end times
    AND (
        -- Condition 1: Arrived within the 8-hour lookback period and was still in the waiting room at target's arrival
        (fed.adt_Arrival_dttm BETWEEN pe.Lookback_Time AND pe.adt_Arrival_dttm
         AND COALESCE(dee.roomed_dttm, fed.ED_DEPARTURE_DTTM) > pe.adt_Arrival_dttm)

        OR

        -- Condition 2: Arrived after the target but overlapped in waiting room during target's period
        (fed.adt_Arrival_dttm > pe.adt_Arrival_dttm
         AND fed.adt_Arrival_dttm <= pe.End_Time
         AND COALESCE(dee.roomed_dttm, fed.ED_DEPARTURE_DTTM) >= pe.adt_Arrival_dttm)
    )
) ID_FIND
	join patient pat on pat.pat_id =  Overlap_PAT_ID

----- File: EM_PATIENT_FOLLOW_UP_AAA2.rdl -----

  select *, @EML from tbl_prov_PI tpp
where
(tpp.ED_Date between @StartDt and @EndDt)
 and
 ( tpp.TxTeam like '%' + @NAME + '%' )
 and

(case when tpp.Reason in('DC and Return Admit','Admitted after DC') then
(case when  tpp.Reason in('DC and Return Admit') and  tpp.TxTeam like '%' + @NAME + '%' then 1 else 0 end) else 1 end = 1)


 and
(case when  tpp.REASON like 'Diagn%' and tpp.DC_Diagnosis_list like '%NSTEMI%' then 0 else 1 end = 1 )

AND
(case when cat_name like 'Diagnosis based criteria' and (
Diagnosis_name LIKE '%dissect%' OR
Diagnosis_name LIKE '%meningitis%' OR
Diagnosis_name LIKE '%pulmonary emboli%' OR
Diagnosis_name LIKE '%appendicit%' OR
Diagnosis_name LIKE '%pseudotumor%' OR
Diagnosis_name LIKE '%spinal epidural%' OR
Diagnosis_name LIKE '%perforated%' OR
(Diagnosis_name LIKE '%myocard% infarction%' and Diagnosis_name not  LIKE '%Rule%myocard%infarction%' and Diagnosis_name not  LIKE '%old%myocard%infarction%') )
then 1 else 0 end = 0)
SELECT 'Megan.Algeo@tuhs.temple.edu' AS email, 'Algeo, Me' AS Namex
UNION ALL
SELECT 'Jack.Allan@tuhs.temple.edu', 'Allan, Ja'
UNION ALL
SELECT 'Linda.Chaille-Arnold@tuhs.temple.edu', 'Chaille'
UNION ALL
SELECT 'Brenda.Arthur@tuhs.temple.edu', 'Arthur, Br'
UNION ALL
SELECT 'Pamela.Bannon@tuhs.temple.edu', 'Bannon, Pa'
UNION ALL
SELECT 'Jeffrey.Barrett@tuhs.temple.edu', 'Barrett, Je'
UNION ALL
SELECT 'Scott.Beaudoin@tuhs.temple.edu', 'Beaudoin, Sc'
UNION ALL
SELECT 'Jordan.Becker2@tuhs.temple.edu', 'Becker, Jo'
UNION ALL
SELECT 'Carly.Blick@tuhs.temple.edu', 'Blick, Ca'
UNION ALL
SELECT 'Caroline.Brandon@tuhs.temple.edu', 'Brandon, Ca'
UNION ALL
SELECT 'Whitney.Cabey@tuhs.temple.edu', 'Cabey, Wh'
UNION ALL
SELECT 'Danielle.Canter@tuhs.temple.edu', 'Canter, Da'
UNION ALL
SELECT 'John.Cernetich@tuhs.temple.edu', 'Cernetich, Jo'
UNION ALL
SELECT 'Thomas.Costantino@tuhs.temple.edu', 'Costantino, Th'
UNION ALL
SELECT 'Michael.DeAngelis@tuhs.temple.edu', 'DeAngelis, Mi'
UNION ALL
SELECT 'Daniel.delPortal@tuhs.temple.edu', 'Del Portal, Da'
UNION ALL
SELECT 'Kathleen.Fane@tuhs.temple.edu', 'Fane, Ka'
UNION ALL
SELECT 'Pauline.Farnsworth@tuhs.temple.edu', 'Farnsworth, Pa'
UNION ALL
SELECT 'Michael.Fiorito@tuhs.temple.edu', 'Fiorito, Mi'
UNION ALL
SELECT 'Emily.Friend2@tuhs.temple.edu', 'Friend, Em'
UNION ALL
SELECT 'Nina.Gentile@tuhs.temple.edu', 'Gentile, Ni'
UNION ALL
SELECT 'Ryan.Gibbons@tuhs.temple.edu', 'Gibbons, Ry'
UNION ALL
SELECT 'Harry.Goett@tuhs.temple.edu', 'Goett, Ha'
UNION ALL
SELECT 'Scott.Goldstein@tuhs.temple.edu', 'Goldstein, Sc'
UNION ALL
SELECT 'Shruti.Gujaran@tuhs.temple.edu', 'Gujaran, Sh'
UNION ALL
SELECT 'Sullivan.Hanback@tuhs.temple.edu', 'Hanback, Su'
UNION ALL
SELECT 'Richard.Harrigan@tuhs.temple.edu', 'Harrigan, Ri'
UNION ALL
SELECT 'Brendan.Hart@tuhs.temple.edu', 'Hart, Br'
UNION ALL
SELECT 'Megan.Healy@tuhs.temple.edu', 'Healy, Me'
UNION ALL
SELECT 'Derek.Isenberg@tuhs.temple.edu', 'Isenberg, De'
UNION ALL
SELECT 'Jessica.Jackson@tuhs.temple.edu', 'Jackson, Je'
UNION ALL
SELECT 'Caroline.Kaigh@tuhs.temple.edu', 'Kaigh, Ca'
UNION ALL
SELECT 'Alyssa.Karl@tuhs.temple.edu', 'Karl, Al'
UNION ALL
SELECT 'Christopher.Karousatos@tuhs.temple.edu', 'Karousatos, Ch'
UNION ALL
SELECT 'David.Karras@tuhs.temple.edu', 'Karras, Da'
UNION ALL
SELECT 'Neena.Kashyap@tuhs.temple.edu', 'Kashyap, Ne'
UNION ALL
SELECT 'Louis.King@tuhs.temple.edu', 'King, Lo'
UNION ALL
SELECT 'James.Labor@tuhs.temple.edu', 'Labor, Ja'
UNION ALL
SELECT 'Marc.Leshner@tuhs.temple.edu', 'Leshner, Ma'
UNION ALL
SELECT 'Mark.Magee@tuhs.temple.edu', 'Magee, Ma'
UNION ALL
SELECT 'Alexander.McGinley@tuhs.temple.edu', 'Mcginley, Al'
UNION ALL
SELECT 'Nevin.McGinley@tuhs.temple.edu', 'McGinley, Ne'
UNION ALL
SELECT 'Rita.McKeever@tuhs.temple.edu', 'McKeever, Ri'
UNION ALL
SELECT 'Erica.McKernan@tuhs.temple.edu', 'McKernan, Er'
UNION ALL
SELECT 'Robert.McNamara@tuhs.temple.edu', 'McNamara, Ro'
UNION ALL
SELECT 'Kendra.Mendez2@tuhs.temple.edu', 'Mendez, Ke'
UNION ALL
SELECT 'Aaron.Miller@tuhs.temple.edu', 'Miller, Aa'
UNION ALL
SELECT 'Jessica.Moore@tuhs.temple.edu', 'Moore, Je'
UNION ALL
SELECT 'Lauren.Murphy2@tuhs.temple.edu', 'Murphy, La'
UNION ALL
SELECT 'Joshua.Nelson@tuhs.temple.edu', 'Nelson, Jo'
UNION ALL
SELECT 'Jessica.Patterson@tuhs.temple.edu', 'Patterson, Je'
UNION ALL
SELECT 'Jennifer.Repanshek@tuhs.temple.edu', 'Repanshek, Je'
UNION ALL
SELECT 'Zachary.Repanshek2@tuhs.temple.edu', 'Repanshek, Za'
UNION ALL
SELECT 'Clare.Roepke@tuhs.temple.edu', 'Roepke, Cl'
UNION ALL
SELECT 'Michelle.Romeo@tuhs.temple.edu', 'Romeo, Mi'
UNION ALL
SELECT 'Jennifer.Rosenbaum@tuhs.temple.edu', 'Rosenbaum, Je'
UNION ALL
SELECT 'Maura.Sammon@tuhs.temple.edu', 'Sammon, Ma'
UNION ALL
SELECT 'Wayne.Satz@tuhs.temple.edu', 'Satz, Wa'
UNION ALL
SELECT 'Kraftin.Schreyer@tuhs.temple.edu', 'Schreyer, Kr'
UNION ALL
SELECT 'Ari.Schwell@tuhs.temple.edu', 'Schwell, Ar'
UNION ALL
SELECT 'Meghan.Shayhorn@tuhs.temple.edu', 'Shayhorn, Me'
UNION ALL
SELECT 'Edward.Siegel@tuhs.temple.edu', 'Siegel, Ed'
UNION ALL
SELECT 'Mari.Siegel@tuhs.temple.edu', 'Siegel, Ma'
UNION ALL
SELECT 'Benjamin.Slovis@tuhs.temple.edu', 'Slovis, Be'
UNION ALL
SELECT 'Jacob.Ufberg@tuhs.temple.edu', 'Ufberg, Ja'
UNION ALL
SELECT 'James.Vandenberg@tuhs.temple.edu', 'Vandenberg, Ja'
UNION ALL
SELECT 'David.Wald@tuhs.temple.edu', 'Wald, Da'
UNION ALL
SELECT 'Anran.Wang@tuhs.temple.edu', 'Wang, An'
UNION ALL
SELECT 'Deena.Wasserman@tuhs.temple.edu', 'Wasserman, De'
UNION ALL
SELECT 'Matthew.Wong@tuhs.temple.edu', 'Wong, Ma'
UNION ALL
SELECT 'Ernest.Yeh@tuhs.temple.edu', 'Yeh, Er';

select top 1 email from (SELECT 'Megan.Algeo@tuhs.temple.edu' AS email, 'Algeo, Me' AS Namex
UNION ALL
SELECT 'Jack.Allan@tuhs.temple.edu', 'Allan, Ja'
UNION ALL
SELECT 'Linda.Chaille-Arnold@tuhs.temple.edu', 'Chaille'
UNION ALL
SELECT 'Brenda.Arthur@tuhs.temple.edu', 'Arthur, Br'
UNION ALL
SELECT 'Pamela.Bannon@tuhs.temple.edu', 'Bannon, Pa'
UNION ALL
SELECT 'Jeffrey.Barrett@tuhs.temple.edu', 'Barrett, Je'
UNION ALL
SELECT 'Scott.Beaudoin@tuhs.temple.edu', 'Beaudoin, Sc'
UNION ALL
SELECT 'Jordan.Becker2@tuhs.temple.edu', 'Becker, Jo'
UNION ALL
SELECT 'Carly.Blick@tuhs.temple.edu', 'Blick, Ca'
UNION ALL
SELECT 'Caroline.Brandon@tuhs.temple.edu', 'Brandon, Ca'
UNION ALL
SELECT 'Whitney.Cabey@tuhs.temple.edu', 'Cabey, Wh'
UNION ALL
SELECT 'Danielle.Canter@tuhs.temple.edu', 'Canter, Da'
UNION ALL
SELECT 'John.Cernetich@tuhs.temple.edu', 'Cernetich, Jo'
UNION ALL
SELECT 'Thomas.Costantino@tuhs.temple.edu', 'Costantino, Th'
UNION ALL
SELECT 'Michael.DeAngelis@tuhs.temple.edu', 'DeAngelis, Mi'
UNION ALL
SELECT 'Daniel.delPortal@tuhs.temple.edu', 'Del Portal, Da'
UNION ALL
SELECT 'Kathleen.Fane@tuhs.temple.edu', 'Fane, Ka'
UNION ALL
SELECT 'Pauline.Farnsworth@tuhs.temple.edu', 'Farnsworth, Pa'
UNION ALL
SELECT 'Michael.Fiorito@tuhs.temple.edu', 'Fiorito, Mi'
UNION ALL
SELECT 'Emily.Friend2@tuhs.temple.edu', 'Friend, Em'
UNION ALL
SELECT 'Nina.Gentile@tuhs.temple.edu', 'Gentile, Ni'
UNION ALL
SELECT 'Ryan.Gibbons@tuhs.temple.edu', 'Gibbons, Ry'
UNION ALL
SELECT 'Harry.Goett@tuhs.temple.edu', 'Goett, Ha'
UNION ALL
SELECT 'Scott.Goldstein@tuhs.temple.edu', 'Goldstein, Sc'
UNION ALL
SELECT 'Shruti.Gujaran@tuhs.temple.edu', 'Gujaran, Sh'
UNION ALL
SELECT 'Sullivan.Hanback@tuhs.temple.edu', 'Hanback, Su'
UNION ALL
SELECT 'Richard.Harrigan@tuhs.temple.edu', 'Harrigan, Ri'
UNION ALL
SELECT 'Brendan.Hart@tuhs.temple.edu', 'Hart, Br'
UNION ALL
SELECT 'Megan.Healy@tuhs.temple.edu', 'Healy, Me'
UNION ALL
SELECT 'Derek.Isenberg@tuhs.temple.edu', 'Isenberg, De'
UNION ALL
SELECT 'Jessica.Jackson@tuhs.temple.edu', 'Jackson, Je'
UNION ALL
SELECT 'Caroline.Kaigh@tuhs.temple.edu', 'Kaigh, Ca'
UNION ALL
SELECT 'Alyssa.Karl@tuhs.temple.edu', 'Karl, Al'
UNION ALL
SELECT 'Christopher.Karousatos@tuhs.temple.edu', 'Karousatos, Ch'
UNION ALL
SELECT 'David.Karras@tuhs.temple.edu', 'Karras, Da'
UNION ALL
SELECT 'Neena.Kashyap@tuhs.temple.edu', 'Kashyap, Ne'
UNION ALL
SELECT 'Louis.King@tuhs.temple.edu', 'King, Lo'
UNION ALL
SELECT 'James.Labor@tuhs.temple.edu', 'Labor, Ja'
UNION ALL
SELECT 'Marc.Leshner@tuhs.temple.edu', 'Leshner, Ma'
UNION ALL
SELECT 'Mark.Magee@tuhs.temple.edu', 'Magee, Ma'
UNION ALL
SELECT 'Alexander.McGinley@tuhs.temple.edu', 'Mcginley, Al'
UNION ALL
SELECT 'Nevin.McGinley@tuhs.temple.edu', 'McGinley, Ne'
UNION ALL
SELECT 'Rita.McKeever@tuhs.temple.edu', 'McKeever, Ri'
UNION ALL
SELECT 'Erica.McKernan@tuhs.temple.edu', 'McKernan, Er'
UNION ALL
SELECT 'Robert.McNamara@tuhs.temple.edu', 'McNamara, Ro'
UNION ALL
SELECT 'Kendra.Mendez2@tuhs.temple.edu', 'Mendez, Ke'
UNION ALL
SELECT 'Aaron.Miller@tuhs.temple.edu', 'Miller, Aa'
UNION ALL
SELECT 'Jessica.Moore@tuhs.temple.edu', 'Moore, Je'
UNION ALL
SELECT 'Lauren.Murphy2@tuhs.temple.edu', 'Murphy, La'
UNION ALL
SELECT 'Joshua.Nelson@tuhs.temple.edu', 'Nelson, Jo'
UNION ALL
SELECT 'Jessica.Patterson@tuhs.temple.edu', 'Patterson, Je'
UNION ALL
SELECT 'Jennifer.Repanshek@tuhs.temple.edu', 'Repanshek, Je'
UNION ALL
SELECT 'Zachary.Repanshek2@tuhs.temple.edu', 'Repanshek, Za'
UNION ALL
SELECT 'Clare.Roepke@tuhs.temple.edu', 'Roepke, Cl'
UNION ALL
SELECT 'Michelle.Romeo@tuhs.temple.edu', 'Romeo, Mi'
UNION ALL
SELECT 'Jennifer.Rosenbaum@tuhs.temple.edu', 'Rosenbaum, Je'
UNION ALL
SELECT 'Maura.Sammon@tuhs.temple.edu', 'Sammon, Ma'
UNION ALL
SELECT 'Wayne.Satz@tuhs.temple.edu', 'Satz, Wa'
UNION ALL
SELECT 'Kraftin.Schreyer@tuhs.temple.edu', 'Schreyer, Kr'
UNION ALL
SELECT 'Ari.Schwell@tuhs.temple.edu', 'Schwell, Ar'
UNION ALL
SELECT 'Meghan.Shayhorn@tuhs.temple.edu', 'Shayhorn, Me'
UNION ALL
SELECT 'Edward.Siegel@tuhs.temple.edu', 'Siegel, Ed'
UNION ALL
SELECT 'Mari.Siegel@tuhs.temple.edu', 'Siegel, Ma'
UNION ALL
SELECT 'Benjamin.Slovis@tuhs.temple.edu', 'Slovis, Be'
UNION ALL
SELECT 'Jacob.Ufberg@tuhs.temple.edu', 'Ufberg, Ja'
UNION ALL
SELECT 'James.Vandenberg@tuhs.temple.edu', 'Vandenberg, Ja'
UNION ALL
SELECT 'David.Wald@tuhs.temple.edu', 'Wald, Da'
UNION ALL
SELECT 'Anran.Wang@tuhs.temple.edu', 'Wang, An'
UNION ALL
SELECT 'Deena.Wasserman@tuhs.temple.edu', 'Wasserman, De'
UNION ALL
SELECT 'Matthew.Wong@tuhs.temple.edu', 'Wong, Ma'
UNION ALL
SELECT 'Ernest.Yeh@tuhs.temple.edu', 'Yeh, Er') ddw where @NAME like Namex

----- File: Gen_Surg_PI.rdl -----
with cte_main as (
select datediff(d,peh.HOSP_ADMSN_TIME, peh.HOSP_DISCH_TIME) Hosp_LOS,
datediff(d,peh.HOSP_ADMSN_TIME, coalesce(peh.HOSP_DISCH_TIME,getdate())) Hosp_LOS_Curr,
peh.pat_enc_Csn_id csnp, peh.pat_id pidp,
peh.HOSP_ADMSN_TIME, peh.HOSP_DISCH_TIME,
(select opp.description from order_proc opp where opp.order_proc_id = op.order_proc_id) gen_surg_cons,op.order_proc_id gsopi,
peh.HOSP_SERV_C,peh.HOSPITAL_AREA_ID,peh.HSP_ACCOUNT_ID HSP_ACCT,op.order_status_c,op.order_inst consult_time,
surg_req.order_inst case_req_time,
(select top 1 zps.name from ZC_PAT_SERVICE ZPS where peh.HOSP_SERV_C = zps.HOSP_SERV_C ) Hosp_Svc,
fed.FIRST_EMERGENCY_DEPARTMENT_ID,fed.ADT_ARRIVAL_DTTM,fed.ED_DEPARTURE_DTTM,
vsu.CASE_SERVICE_NAME,vsu.PAT_IN_ROOM_DATETIME,vsu.PAT_OUT_ROOM_DATETIME,vsu.SCHED_LOC_NAME,vsu.PNL_1_PRIM_PROC_AS_ORDERED,
oco.CASE_ID,oca.CASE_BEGIN_INSTANT, oca.case_end_instant,oca.TIME_SCHEDULED,

(
select ICU_dept + ', In Time: ' + InDTTM + ', LOS: ' + LOS  + ', ' AS 'data()'
from (
select (Select top 1 department_name from clarity_dep cdep where cdep.DEPARTMENT_ID = icu.DEPARTMENT_ID) ICU_dept,
department_id,cast(In_Dttm as varchar(30)) InDTTM, cast(datediff(hh,IN_DTTM,Out_DTTM) as varchar(4)) LOS
from F_PAT_ICU_LOCATION ICU where icu.PAT_ENC_CSN_ID = fed.pat_enc_csn_id
)  ff FOR XML PATH('')

) as ICU_data,


(SELECT DX_NAME  + ', ' AS 'data()'   FROM            PAT_ENC_DX INNER JOIN
  PAT_ENC AS JJ ON PAT_ENC_DX.PAT_ENC_CSN_ID = JJ.PAT_ENC_CSN_ID INNER JOIN
CLARITY_EDG ON PAT_ENC_DX.DX_ID = CLARITY_EDG.DX_ID
WHERE        (JJ.PAT_ENC_CSN_ID = peh.pat_enc_csn_id ) FOR XML PATH('')) as DX_name


 from pat_enc_HSP peh join order_proc op on peh.PAT_ENC_CSN_ID = op.pat_enc_Csn_ID and op.proc_ID = '71940'
 left outer join f_ed_encounters fed on peh.PAT_ENC_CSN_ID = fed.PAT_ENC_CSN_ID

 left outer join order_proc surg_req on peh.PAT_ENC_CSN_ID = surg_req.pat_enc_Csn_ID and surg_req.proc_id = '87704'
 and op.ORDER_INST < surg_req.order_inst
  left outer join OR_CASE_ORDER_IDS oco on oco.ORDER_ID = surg_req.order_proc_id
  left outer join or_case oca on oca.OR_CASE_ID = oco.case_id
  left outer join  V_SURGERY vsu on vsu.case_id = oco.CASE_ID and vsu.CASE_SERVICE_NAME = 'Trauma/ACS'
 where peh.HOSP_ADMSN_TIME  between @Start_Date and @End_Date
 and  op.order_inst between peh.HOSP_ADMSN_TIME and  getdate() and op.instantiated_time is not null
and ( peh.HOSPITAL_AREA_ID = '10152' or fed.FIRST_EMERGENCY_DEPARTMENT_ID = '3050047')
)

select * , datediff(hh,CaseReqTm,Case_Sched) Request2Sched, (select top 1 pat_mrn_id from patient pat where pat.pat_id = pidp) MRN from (
select min(RK_Cons) RK_GS_CONS,Min(RK_case_req) CaseReq,Hosp_LOS,Hosp_LOS_Curr,csnp,pidp,HOSP_ADMSN_TIME,HOSP_DISCH_TIME,gen_surg_cons,
HSP_ACCT,min(consult_time) cons_time,Min(case_req_time) CaseReqTm,
case when min(consult_time) < Min(TIME_SCHEDULED) then 1 else 0 end as Consb4Case,

Hosp_Svc,FIRST_EMERGENCY_DEPARTMENT_ID,ADT_ARRIVAL_DTTM,ED_DEPARTURE_DTTM,CASE_SERVICE_NAME,min(PAT_IN_ROOM_DATETIME) InORtm,
min(PAT_OUT_ROOM_DATETIME) OutORtm,
SCHED_LOC_NAME,PNL_1_PRIM_PROC_AS_ORDERED,min(CASE_ID) caseID,min(CASE_BEGIN_INSTANT) Case_Start,min(case_end_instant) Case_End,min(TIME_SCHEDULED) Case_Sched
,ICU_data,DX_name
  from (
select ROW_NUMBER() OVER (PARTITION BY pidp,csnp ORDER BY gsopi)as RK_Cons,
ROW_NUMBER() OVER (PARTITION BY pidp,csnp ORDER BY case_id)as RK_case_req,* from CTE_main
) CRR

group by Hosp_LOS,Hosp_LOS_Curr,csnp,pidp,HOSP_ADMSN_TIME,HOSP_DISCH_TIME,gen_surg_cons,
	Hosp_Svc,FIRST_EMERGENCY_DEPARTMENT_ID,ADT_ARRIVAL_DTTM,ED_DEPARTURE_DTTM,CASE_SERVICE_NAME,
SCHED_LOC_NAME,PNL_1_PRIM_PROC_AS_ORDERED,ICU_data,DX_name,HSP_ACCT
) PPP where ConsB4Case = 1

----- File: Adm_Sites_Data.rdl -----
if object_id('tempdb..#sde') is not null
   drop table #sde;

with cte_sde as (
	  select see.ELEMENT_ID,see.PAT_ENC_CSN_ID,CONTACT_SERIAL_NUM,see.PAT_ID,sed.CUR_VALUE_DATETIME,SMRTDTA_ELEM_VALUE site_alg
	  ,CUR_value_source
	  FROM SMRTDTA_ELEM_ENCOUNTER see
	  join  SMRTDTA_ELEM_DATA sed on  sed.hlv_id = see.hlv_id and see.element_id like 'TUHSED#754'
  left outer join SMRTDTA_ELEM_VALUE sev on sed.HLV_ID = sev.HLV_ID

 where     cur_value_datetime between @startdt and @enddt)
 Select * into #sde from cte_sde ;


 select csn,ED_site,admMonth,admLOS,site_algorithm,Provider,Order_INP_OBS,adm_where,Bed_name,Room,RoomDept,Hospitalist_IM,Hospitalist,att,
case when  site_algorithm like 'MC' then 1 else 0 end TC,case when  site_algorithm like 'MC/JC' then 1 else 0 end TC_JC,
case when  site_algorithm like 'MC/EC/JC' then 1 else 0 end TC_EC_JC,case when  site_algorithm like 'NA' then 1 else 0 end Other
 from (
 select kss.*, coalesce((select top 1 site_alg from #sde sde where sde.PAT_ENC_CSN_ID = csn),'NA') site_algorithm,
 (select top 1 prov_name from CLARITY_SER cs where cs.PROV_ID = att ) Provider,
  (select top 1 ROOM_NAME   from CLARITY_ROM cr where cr.ROOM_ID = peh.room_id) Room,

  (select top 1 department_name from clarity_dep cd where cd.department_id = (select top 1 DEPARTMENT_ID from CLARITY_ROM cr where cr.ROOM_ID = peh.room_id)) RoomDept,
 case when discription like '%INPAT%' then 'INP Order' when  discription like '%OBSE%' then 'OBS Order' end as Order_INP_OBS,
 (
  select top 1 Bed_label  from CLARITY_BED cb where cb.BED_ID = peh.BED_ID) Bed_name,peh.HOSP_SERV_C ,
  case when peh.HOSP_SERV_C in ('180','112','169') then 1 else 0 end as Hospitalist_IM,
  case when peh.HOSP_SERV_C in ('169') then 1 else 0 end as Hospitalist,

 (select top 1 zps.name from ZC_PAT_SERVICE ZPS where   zps.HOSP_SERV_C = peh.HOSP_SERV_C ) HospService,peh.HOSPITAL_AREA_ID,peh.BED_ID,peh.DEPARTMENT_ID,
 Case when peh.HOSPITAL_AREA_ID = '10153' then 'JC' when peh.HOSPITAL_AREA_ID = '10152' then 'TC'
 when peh.HOSPITAL_AREA_ID in('3050000001','3050000800') then 'EH_P6' else 'oth'  end Adm_where

 from (
select fed.PAT_ENC_CSN_ID csn,LAST_ED_ATTEND_PROV_ID att, fed.last_emergency_department_id,
Case when fed.last_emergency_department_id in('3050038') then 'EC' when fed.last_emergency_department_id in('3050047') then 'TC'
when fed.last_emergency_department_id in('3050218') then 'JC' END as ED_Site,

case when
fed.ED_DISPOSITION_C = '3' then 'Adm' when fed.ED_DISPOSITION_C = '10' then 'Obs' end disp,
datepart(m,fed.ADT_ARRIVAL_DATE) admMonth,datediff(hh,peh.HOSP_ADMSN_TIME, peh.HOSP_DISCH_TIME) admLOS,
--
(select top 1 display_name from order_proc op where proc_id in ('263','106368','66421') and op.PAT_ENC_CSN_ID = fed.pat_enc_csn_id) display
,
(select top 1 description from order_proc op where proc_id in ('263','106368','66421') and op.PAT_ENC_CSN_ID = fed.pat_enc_csn_id) discription
 from f_ed_encounters fed
 join pat_enc_hsp peh on peh.pat_enc_csn_id = fed.PAT_ENC_CSN_ID

 where fed.last_emergency_department_id in('3050038','3050047','3050218') and

  fed.ED_DISPOSITION_C in ('3','10') and fed.adt_arrival_date between  @startdt and @enddt
  )
  KSS join PAT_ENC_HSP peh on peh.pat_enc_csn_id = csn

  ) JJJ  where  last_emergency_department_id in (@First_ED)

----- File: CT_TAT_RH_Yesterday_Shift.rdl -----
DECLARE @AWOC AS INT = 120;
DECLARE @AWOCSD AS INT = 193;
DECLARE @AWOOC AS INT = 75;
DECLARE @AWOOCSD AS INT = 128;
DECLARE @CSOC AS INT = 64;
DECLARE @CSOCSD AS INT = 112;
DECLARE @CVOC AS INT = 94;
DECLARE @CVOCSD AS INT = 170;
DECLARE @HDOC AS INT = 69;
DECLARE @HDOCSD AS INT = 125;
DECLARE @OWOC AS INT = 105;
DECLARE @OWOCSD AS INT = 167;
DECLARE @OWOOC AS INT = 68;
DECLARE @OWOOCSD AS INT = 118;
DECLARE @AWOP AS INT = 170;
DECLARE @AWOPSD AS INT = 257;
DECLARE @AWOOP AS INT = 118;
DECLARE @AWOOPSD AS INT = 188;
DECLARE @CSOP AS INT = 116;
DECLARE @CSOPSD AS INT = 205;
DECLARE @CVOP AS INT = 109;
DECLARE @CVOPSD AS INT = 187;
DECLARE @HDOP AS INT = 98;
DECLARE @HDOPSD AS INT = 163;
DECLARE @OWOP AS INT = 151;
DECLARE @OWOPSD AS INT = 229;
DECLARE @OWOOP AS INT = 118;
DECLARE @OWOOPSD AS INT = 192;
DECLARE @AWCP AS INT = 49;
DECLARE @AWCPSD AS INT = 94;
DECLARE @AWOCP AS INT = 43;
DECLARE @AWOCPSD AS INT = 84;
DECLARE @CSCP AS INT = 51;
DECLARE @CSCPSD AS INT = 127;
DECLARE @CVCP AS INT = 15;
DECLARE @CVCPSD AS INT = 31;
DECLARE @HDCP AS INT = 28;
DECLARE @HDCPSD AS INT = 59;
DECLARE @OWCP AS INT = 45;
DECLARE @OWCPSD AS INT = 91;
DECLARE @OWOCP AS INT = 49;
DECLARE @OWOCPSD AS INT = 107;
--Declare @StartDt as DateTime = '1/18/2025' ; -- '11/1/2019'
--Declare @EndDt as DateTime = '1/23/2025' ;

--flo 1604160292
--flt 1602416009





  WITH CTE_CTa as (select *


   from (
  select  [ORDER_PROC_ID]      ,[PAT_ID]
      ,[PAT_ENC_CSN_ID] DICSN  ,[PROC_ID] procid
         ,[DESCRIPTION] DIname
      ,[ORDER_INST]      ,[DISPLAY_NAME]           ,[RESULT_TIME],
	   (SELECT top 1 ord_quest_resp FROM CLARITY..ord_spec_quest osq WHERE osq.ORD_QUEST_ID IN('16626224')and osq.ORDER_ID = op.ORDER_PROC_ID) rhyn

   --   ,(select AUDIT_TM from ORDER_RAD_AUDIT ORA where  ORA.LINE = 1 and ORA.order_PROC_ID = OP.ORDER_PROC_ID) as ordertm
  ,(select top 1 AUDIT_TM from ORDER_RAD_AUDIT ORA where  ORA.AUDIT_ORDER_STAT_C = 30 and ORA.order_PROC_ID = OP.ORDER_PROC_ID) as orderComp
    ,(select top 1 AUDIT_TM from ORDER_RAD_AUDIT ORA where  ORA.AUDIT_ORDER_STAT_C = 10 and ORA.order_PROC_ID = OP.ORDER_PROC_ID) as orderBegn
   ,(select top 1 AUDIT_TM from ORDER_RAD_AUDIT ORA where  ORA.AUDIT_ORDER_STAT_C = 70 and ORA.order_PROC_ID = OP.ORDER_PROC_ID) as prelim
      ,(select top 1 AUDIT_TM from ORDER_RAD_AUDIT ORA where  ORA.AUDIT_ORDER_STAT_C = 99  and ORA.order_PROC_ID = OP.ORDER_PROC_ID) as final
, (select        top (1) ip_flwsht_meas_2.meas_value
from            clarity..pat_enc as pat_enc_3 right outer join
    clarity..ip_flwsht_rec as ip_flwsht_rec_2 on pat_enc_3.inpatient_data_id = ip_flwsht_rec_2.inpatient_data_id right outer join
   clarity..ip_flwsht_meas as ip_flwsht_meas_2 on ip_flwsht_rec_2.fsd_id = ip_flwsht_meas_2.fsd_id
   where        (pat_enc_3.pat_enc_csn_id = op.PAT_ENC_CSN_ID) and (ip_flwsht_meas_2.flo_meas_id = '1604160292') and (ip_flwsht_meas_2.meas_value is not null)
   order by ip_flwsht_meas_2.recorded_time desc) as triagealert
  from

   ORDER_PROC OP WHERE proc_id in('33770','222510') AND order_status_c = '5'
    and OP.ORDER_INST between '2025-01-10 00:00:00.000' and '2025-01-23 00:00:00.000' AND OP.RESULT_TIME is not null

 ) KJH -- where rhyn like 'Yes' or procid = '222510'

 )
,
 CTE_CT as (
select * from CTE_CTa where (rhyn like 'Yes' or triagealert like 'Trauma Eval'  or procid = '222510')

),

CTE_ED as (Select FED.PAT_ENC_CSN_ID FCSN,
fed.FIRST_EMERGENCY_DEPARTMENT_ID,
FED.ADT_ARRIVAL_DTTM, FED.ED_DISPOSITION_C disp,FED.ED_DISPOSITION_DTTM from F_ED_ENCOUNTERS FED where FED.ADT_ARRIVAL_DTTM between @StartDt and @EndDt
)

select *,
case when FIRST_EMERGENCY_DEPARTMENT_ID = '3050047' then 'TC'
when FIRST_EMERGENCY_DEPARTMENT_ID = '3050038' then 'EC'
when FIRST_EMERGENCY_DEPARTMENT_ID = '3050218' then 'JC'
when FIRST_EMERGENCY_DEPARTMENT_ID = '3070021' then 'CHH'
 else 'Oth' end as Site

from (
select *,

case when proc_Id like 'Head' then
(case when ord2Prelim_FINAL < @HDOP then 1 else 0 end)
 else 0 end hdO2P_G,
 case when proc_Id like 'Head' then
(case when ord2Prelim_FINAL between @HDOP and @HDOPSD then 1 else 0 end)
 else 0 end hdO2P_Y,
 case when proc_Id like 'Head' then
(case when ord2Prelim_FINAL > @HDOPSD then 1 else 0 end)
 else 0 end hdO2P_R,
case when proc_Id like 'Head' then
(case when Comp2Prelim_FINAL < @HDCP then 1 else 0 end)
 else 0 end hdC2P_G,
 case when proc_Id like 'Head' then
(case when Comp2Prelim_FINAL between @HDCP and @HDCPSD then 1 else 0 end)
 else 0 end hdC2P_Y,
 case when proc_Id like 'Head' then
(case when Comp2Prelim_FINAL > @HDCPSD then 1 else 0 end)
 else 0 end hdC2P_R,
case when proc_Id like 'Head' then
(case when Ord2Compl < @HDOC then 1 else 0 end)
 else 0 end hdO2C_G,
 case when proc_Id like 'Head' then
(case when Ord2Compl between @HDOC and @HDOCSD then 1 else 0 end)
 else 0 end hdO2C_Y,
 case when proc_Id like 'Head' then
(case when Ord2Compl > @HDOCSD then 1 else 0 end)
 else 0 end hdO2C_R

  from (
Select * ,
 case
 when Display_name like '%head%' then 'Head'
 when (Display_name like '% WITH %' or Display_name like '% W %' or  Display_name like '%angio%') then 'Other W/' else 'Other WO'  end as PROC_ID,

 case when datediff(mi, COALESCE(prelim,final),ED_DISPOSITION_DTTM) between '0' and '1200' then 1 else 0 end as EDinfluence,
Datediff(mi,Order_INST,prelim) as Ord2Prelim,
Datediff(mi,OrderComp,prelim) as Comp2Prelim,
Datediff(mi,Order_INST,OrderComp) as Ord2Compl,
Datediff(mi,Order_INST,COALESCE(prelim,final)) as Ord2Prelim_FINAL,
Datediff(mi,OrderComp,COALESCE(prelim,final)) as Comp2Prelim_FINAL
from
(
Select CTE_CT.*, CTE_ED.*,Case when DIname like '% W %' then 1 else 0 end as Contrast,case when datepart(hh,ORDER_INST) between '0' and '8' then '1st'  when datepart(hh,ORDER_INST) between '9' and '16' then '2nd'
--when datepart(hh,ORDER_INST) between '0' and '8' then '3rd'
else '3rd' end as Shift,
(SELECT   TOP 1     dbo.PATIENT.SEX_C
FROM            dbo.F_ED_ENCOUNTERS as FED INNER JOIN
                         dbo.PATIENT ON FED.PAT_ID = dbo.PATIENT.PAT_ID
WHERE        (FED.PAT_ENC_CSN_ID = FCSN)) as Gender

,(SELECT        TOP (1) CASE WHEN EVENT_DISPLAY_NAME LIKE 'Trauma Activat%' THEN 1 ELSE 0 END AS trr
FROM            dbo.ED_IEV_EVENT_INFO INNER JOIN
                         dbo.ED_IEV_PAT_INFO ON dbo.ED_IEV_EVENT_INFO.EVENT_ID = dbo.ED_IEV_PAT_INFO.EVENT_ID
WHERE        (CASE WHEN EVENT_DISPLAY_NAME LIKE 'Trauma Activat%' THEN 1 ELSE 0 END = 1) AND
(dbo.ED_IEV_PAT_INFO.PAT_ENC_CSN_ID = FCSN) AND (dbo.ED_IEV_EVENT_INFO.EVENT_TYPE = '1603438201')
                         AND (dbo.ED_IEV_PAT_INFO.TYPE_ID = '45') ) as TRA


from CTE_CT inner join CTE_ED on  DICSN = FCSN
where ORDER_INST BETWEEN ADT_ARRIVAL_DTTM and ED_DISPOSITION_DTTM
) as DIF
Where --TRA is null and
OrderComp is not null
) ctt where EDInfluence = 1
) HHG

----- File: APP_Daily_Monthly_ALL_Not_Site.rdl -----
Select Mid_name,EDsite,yyear,mmonth,dday,count(csn) patients,avg(ESI *1.0) ESIavg from (
select cast(esi as int) ESI,yyear,mmonth,dday, csn,EDsite,
coalesce(keymid_name,'other') Mid_Name

 from (
select coalesce(fed.ACUITY_LEVEL_C,'4') esi,fed.ADT_ARRIVAL_DTTM,dee.ROOMED_DTTM,dee.TRIAGE_END_DTTM,
datepart(yy,coalesce(dee.roomed_dttm,fed.adt_arrival_dttm)) yyear,
datepart(mm,fed.adt_arrival_date) mmonth,datepart(dd,fed.adt_arrival_dttm) dday,
fed.PAT_ENC_CSN_ID csn,fed.pat_id, fed.ED_DISPOSITION_C,dee.KEY_MIDLEVEL_ID,
case when fed.FIRST_EMERGENCY_DEPARTMENT_ID like '3050047' then 'ALL'
 when fed.FIRST_EMERGENCY_DEPARTMENT_ID like '3050038' then 'ALL'
  when fed.FIRST_EMERGENCY_DEPARTMENT_ID like '3050218' then 'ALL'
   --when fed.FIRST_EMERGENCY_DEPARTMENT_ID like '3070021' then 'ALL'
    end as EDsite,
(Select top 1 prov_name from clarity_SER cs where cs.PROV_ID = KEY_MIDLEVEL_ID) KeyMid_name
 from f_ed_encounters fed
join dm_ed_enc dee on dee.pat_enc_Csn_id = fed.PAT_ENC_CSN_ID

where fed.ADT_ARRIVAL_DATE between @Start and @End and fed.FIRST_EMERGENCY_DEPARTMENT_ID in('3050047','3050038','3050218')
) PP where KEY_MIDLEVEL_ID is not null
) QQ group by Mid_name,EDsite,yyear,mmonth,dday

----- File: CT_LDCT_Union_Screening25.rdl -----
if object_id('tempdb..#ctscr') is not null
drop table #ctscr;
WITH cte_ctscr AS (
    SELECT
        GG.PAT_ENC_CSN_ID,
		(Select (Select top 1 department_name from clarity_dep cd where cd.DEPARTMENT_ID = pe.department_id) site from pat_enc pe where pe.PAT_ENC_CSN_ID = gg.PAT_ENC_CSN_ID) Location,
        GG.PAT_ID,
        GG.ORDER_INST,
        GG.DISPLAY_NAME,
 CASE
            WHEN LEN(LDCT_READ) > 0 then LDCT_READ else null end AS Ca_CT_extracted_text
    FROM (
        SELECT
           REPLACE(
                (
                    SELECT ori.IMPRESSION + ', ' AS 'data()'
                    FROM ORDER_IMPRESSION ori
                    WHERE ori.ORDER_PROC_ID = jj.order_proc_id
                    FOR XML PATH('')
                ), ':,',':') + 'END' AS LDCT_READ,

            jj.order_proc_id,
            jj.ORDER_INST,
            jj.pat_id,
            jj.PAT_ENC_CSN_ID,
            jj.DISPLAY_NAME
        FROM (
            SELECT *
            FROM order_proc
            WHERE proc_id = '100289'
            AND RADIOLOGY_STATUS_C = '99'
            AND order_class_c = '44'
            AND order_inst > '1/1/2018'
        ) JJ
    ) GG
    WHERE CHARINDEX('END', LDCT_READ) > 0
    AND CHARINDEX('Impression', LDCT_READ) > 0
)

SELECT * INTO #ctscr FROM cte_ctscr;

select ctt.*,datepart(mm,order_inst) Order_Month, datediff(yy,BIRTH_DATE,order_inst) age,case when sex_c = '1'
then 'female' when sex_c = '2' then 'male' else 'oth' end as gender,pat.PAT_MRN_ID MRN,pat.PAT_NAME
,    '1' Scores ,

  (select        top (1) ip_flwsht_meas_2.meas_value
from            clarity..pat_enc as pat_enc_3 right outer join
    clarity..ip_flwsht_rec as ip_flwsht_rec_2 on pat_enc_3.inpatient_data_id = ip_flwsht_rec_2.inpatient_data_id right outer join
   clarity..ip_flwsht_meas as ip_flwsht_meas_2 on ip_flwsht_rec_2.fsd_id = ip_flwsht_meas_2.fsd_id
   where        (pat_enc_3.pat_id = ctt.pat_id) and (ip_flwsht_meas_2.flo_meas_id = '2101708001') and (ip_flwsht_meas_2.meas_value is not null)
   order by ip_flwsht_meas_2.recorded_time desc) as Emp_Union
from #ctscr ctt left outer join patient pat on ctt.PAT_ID = pat.pat_id
where order_inst between @startdt and @enddt

----- File: Delinquent_Charts_7_to_14_day_Report CHH.rdl -----
with cte_main as (
select top 3350 csn1,cast(Last_Update_TM as varchar(35)) UPD_TM,not_signed,USN,'Possible Deficiency' as NotComplete, NotCompleted,no_MDM,no_HPI,no_exam,no_attest,no_proc_attest,UCL_Filed,ucl2,ucl,
cast(ADT_ARRIVAL_DTTM as varchar(35)) ARR_TM,DISPO,ED_Site,First_Att,Attd_long,mrn,coalesce(mEMAIL2L,'NA') midlevel,
CASE
when len(coalesce(mEMAIL2L,'NA')) > 5 and COALESCE(no_attest,'0') = '0' then mEMAIL2L
when len(coalesce(mEMAIL2L,'NA')) > 5 and First_Att = 'NA' then mEMAIL2L
when len(coalesce(mEMAIL2L,'NA')) > 5 and COALESCE(no_attest,'0') = '1' then EMAIL2L
else (Case when EMAIL2L is null then 'WAYNE.SATZ@TUHS.TEMPLE.EDU' else EMAIL2L end)  end as EMAILL ,APP,sflag
from (
select 'csn-' + cast(csn as varchar(12)) csn1,Last_Update_TM,
COALESCE(UCL,'0') UCL,
COALESCE(not_signed,'0') not_signed,USN,
COALESCE(NotCompleted,'0') NotCompleted,
COALESCE(no_MDM,'0') no_MDM,
COALESCE(no_HPI,'0') no_HPI,
COALESCE(no_exam,'0') no_exam,
COALESCE(no_attest,'0') no_attest,
COALESCE(no_proc_attest,'0') no_proc_attest,
COALESCE(UCL_Filed,'0') UCL_Filed,ucl2,
ADT_ARRIVAL_DTTM,DISPO,
case
when FIRST_EMERGENCY_DEPARTMENT_ID = '3070021' then 'CHH'
 when FIRST_EMERGENCY_DEPARTMENT_ID = '3050047' then 'TC'
when FIRST_EMERGENCY_DEPARTMENT_ID = '3050038' then 'EC'
when FIRST_EMERGENCY_DEPARTMENT_ID = '3050218' then 'JC'  end ED_Site,
First_Att,Attd_long,pMRN,lnameD,	FirstN	,mrn,midlevel,sflag,
(case when left(FirstN,4) like '%RITA%' then 'Rita' else FirstN  end) + '.' + Case when left(lnameD, 4) like 'Del%' then 'DelPortal'
when left(lnameD, 4) like 'CHAI%' then 'Arnold'
when left(lnameD, 4) like 'FRIE%' then 'Friend2'
when left(lnameD, 4) like 'MURP%' then 'Murphy2'
when left(lnameD, 4) like 'MEND%' then 'Mendez2'
when left(lnameD, 4) like 'BECK%' then 'Becker2'
 else lnameD end  + '@TUHS.TEMPLE.EDU'   as EMAIL2L,

 mFirstN + '.' + Case when left(mlnameD, 4) like 'Del%' then 'DelPortal'
when left(mlnameD, 4) like 'CHAI%' then 'Arnold'
 else mlnameD end  + '@TUHS.TEMPLE.EDU'   as mEMAIL2L,APP
 from (
select ww.csn,Last_Update_TM,UCL,not_signed,NotCompleted,no_MDM,no_HPI,no_exam,no_attest,no_proc_attest,


coalesce(not_signed,no_MDM,no_HPI,no_exam,no_attest,no_proc_attest


) sflag, --null is good exc for ucl so made it inverse



(select top 1 UNSIGNED_YN
  from hno_info  where pat_enc_csn_id = csn and ip_note_type_c = '19' order by NOTE_ID desc) USN,ucl2,

UCL_Filed,ADT_ARRIVAL_DTTM,
case when ED_DISPOSITION_C = '1' then 'DC'
when ED_DISPOSITION_C = '2' then 'TRN'
when ED_DISPOSITION_C = '3' then 'ADM'
when ED_DISPOSITION_C = '4' then 'AMA'
when ED_DISPOSITION_C = '8' then 'EXP'
when ED_DISPOSITION_C = '10' then 'OBS'
when ED_DISPOSITION_C = '20' then 'CRC'
else 'OTH' end DISPO,
FIRST_EMERGENCY_DEPARTMENT_ID,COALESCE(First_Att,'NA') First_Att,COALESCE(Attd_long,'NA') Attd_long,pMRN,midlevel,midlevel as APP,
                CASE
                    WHEN LEN(First_Att) > 2 THEN REPLACE(REPLACE(LEFT(First_Att, CHARINDEX(' ', First_Att)), ',', ''), ' ', '')
                    ELSE 'SATZ'
                END AS lnameD,
                CASE
                    WHEN LEN(midlevel) > 2 THEN REPLACE(REPLACE(LEFT(midlevel, CHARINDEX(' ', midlevel)), ',', ''), ' ', '')
                    ELSE 'SATZ'
                END AS mlnameD,
                CASE
                    WHEN CHARINDEX(',', First_Att) > 0 THEN LTRIM(SUBSTRING(First_Att, CHARINDEX(',', First_Att) + 1, LEN(First_Att)))
                    ELSE First_Att
                END AS FirstN,
                CASE
                    WHEN CHARINDEX(',', midlevel) > 0 THEN LTRIM(SUBSTRING(midlevel, CHARINDEX(',', midlevel) + 1, LEN(midlevel)))
                    ELSE midlevel
                END AS mFirstN,
 pat_mrn_ID mrn from (
SELECT
    hh.csn,
   -- MAX(hh.msval) AS msval,
    MAX(hh.Last_Update_TM) AS Last_Update_TM,
        MAX(CASE WHEN hh.metric_id = '88024' THEN hh.msval END) AS UCL,
    MAX(CASE WHEN hh.metric_id = '160649365' THEN hh.msval END) AS not_signed,
    MAX(CASE WHEN hh.metric_id = '160649366' THEN hh.msval END) AS NotCompleted,
    MAX(CASE WHEN hh.metric_id = '160649367' THEN hh.msval END) AS no_MDM,
    MAX(CASE WHEN hh.metric_id = '160649368' THEN hh.msval END) AS no_HPI,
    MAX(CASE WHEN hh.metric_id = '160649369' THEN hh.msval END) AS no_exam,
    MAX(CASE WHEN hh.metric_id = '160659361' THEN hh.msval END) AS no_attest,
    MAX(CASE WHEN hh.metric_id = '160659461' THEN hh.msval END) AS no_proc_attest,
    MAX(CASE WHEN hh.metric_id = '160684249' THEN hh.msval END) AS UCL_Filed,
    MAX(fed.ADT_ARRIVAL_DTTM) AS ADT_ARRIVAL_DTTM,
    MAX(fed.ED_DISPOSITION_C) AS ED_DISPOSITION_C,
    MAX(fed.FIRST_EMERGENCY_DEPARTMENT_ID) AS FIRST_EMERGENCY_DEPARTMENT_ID,
    MAX(cs_att_first.prov_name) AS First_Att,
    MAX(cs_attd_long.prov_name) AS Attd_long,
	MAX(cs_mid.prov_name) AS Midlevel,
	 fed.pat_id pMRN,max(ccucl) ucl2
FROM (
SELECT FIRST_INCLUDE_DTTM,last_update_dttm,rdm.metrics_id metric_id,rdm.METRIC_STRING_VALUE msval,rdm.line line2,rdm.METRIC_LAST_UPD_TM Last_Update_TM,
	rdata.record_id,rmem.line line1,rdata.NETWORKED_ID pidr, rdata.RECORD_CREATION_DT contact_date,networked_CSN csn,



	(select top 1 proc_code1 from (
Select EPT_CSN UCSN
 ,(select top 1 cee.proc_code FROM clarity_EAP cee where cee.proc_id = ucl.procedure_id order by ucl_id desc) proc_code1
   FROM CLARITY_UCL UCL where ucl.EPT_CSN = networked_csn and
    UCL.procedure_id in ('23748','23750','23732','23734','23736','23738','23740','99999','23578') and UCL.Department_id in('3070021')

	 ) pc ) ccucl

   FROM REG_DATA_MEMBERSHP rmem INNER JOIN REGISTRY_DATA_INFO rdata
    ON rmem.RECORD_ID=rdata.RECORD_ID
	left outer join REG_DATA_METRICS rdm on rdata.record_id = rdm.RECORD_ID
	 WHERE rmem.REGISTRY_STATUS_C=1
	and REGISTRY_ID in(100382) and  rdata.RECORD_CREATION_DT between Dateadd(d,-7,getdate()) and Dateadd(d,-4,getdate())
	and metrics_ID in(49364,160649364,49370,82080,88001,88024,160649365,160649366,160649367,160649368,160649369,160659361,160659461,160684249,160688023)

	) hh
	join f_ed_encounters fed on fed.PAT_ENC_CSN_ID = csn
	left outer join DM_ED_ENC dee on dee.pat_enc_Csn_id = csn

LEFT JOIN clarity_ser cs_att_first ON cs_att_first.prov_id = fed.FIRST_ED_ATTEND_PROV_ID
LEFT JOIN clarity_ser cs_attd_long ON cs_attd_long.prov_id = fed.LONGEST_ED_ATTEND_PROV_ID
LEFT JOIN clarity_ser cs_mid ON cs_mid.prov_id = dee.KEY_MIDLEVEL_ID
where fed.FIRST_EMERGENCY_DEPARTMENT_ID in ('3070021')  group by hh.csn,fed.pat_id
) WW join patient pat on pat.pat_id = pMRN
) NN where sflag is not null or ucl2 is null or UCL_Filed = '0'
) KKF

 where
ucl2 is null or (
 (case when len(coalesce(mEMAIL2L,'NA')) > 5 and no_MDM = '1' and not_signed ='0' and no_exam = '0' and no_attest = '0' then 1 else
(case when no_MDM = '1'  and not_signed ='0' and no_exam = '0' and no_attest = '0' and no_proc_attest = '0' then 1 else
 (case when coalesce(First_Att,mEMAIL2L,'NA' ) = 'NA' then 1 else (case when NotCompleted = '0' and no_attest = '2' then 0 else
 (case when NotCompleted = '0' then 1 else (case when not_signed ='1' and USN is NULL and no_MDM = '0'  and no_exam = '0' and no_attest = '0' and no_proc_attest = '0'
 then 1 else 0 end) end) end
 ) end) end) end  = 0)
 )

 -- and (First_Att like '%deangel%' or First_Att like '%satz%' or First_Att like '%king%' or First_Att like '%labor%' or First_Att like '%wald%' or First_Att like '%Allan%' or First_Att like '%schwell%')
 ),
 CTE_EMAIL as (
 select emaill EML from CTE_main cm group by emaill
 )
 ,CTE_MID as (
  select midlevel EML from CTE_main cmm where midlevel not like 'NA' group by midlevel
 ),
 cte_emal as (

    SELECT '1' AS EML,
           (
               SELECT EML + ';'
               FROM (
                   SELECT EML FROM CTE_EMAIL
                   UNION
                   SELECT EML FROM CTE_MID
               ) AS SubQuery
               FOR XML PATH('')
           ) AS emlData

 )

 select *, (select top 1 emlData from cte_emal cme) EMLALL
 from cte_main cmm where ARR_TM < dateadd(d,-3,getdate()) and First_Att not like 'NA'

----- File: Attending EM CodingADMsTrns1.rdl -----
--declare @startdt as datetime = '1/1/2023' ;
--declare @enddt as datetime = '1/5/2023' ;

if object_id('tempdb..#bill') is not null
   drop table #bill;
   if object_id('tempdb..#cte_main') is not null
   drop table #cte_main;

with cte_main as (
select fed.PAT_ID pid,fed.pat_enc_csn_id csnf,fed.ed_disposition_c,pat_mrn_id MRN,
fed.first_emergency_department_ID,fed.last_emergency_department_ID,fed.adt_arrival_dttm,fed.ed_disposition_dttm,fed.ed_departure_dttm,
fed.acuity_level_c,ded.[KEY_ATND_PROV_ID]
,[KEY_MIDLEVEL_ID],[KEY_RESIDENT_ID],
ded.roomed_dttm,[TRIAGE_START_DTTM],[TRIAGE_END_DTTM],
datediff(yy,pat.BIRTH_DATE,fed.adt_arrival_dttm) Age_yr,
(select CRV.REASON_VISIT_NAME DX_NAME from CL_RSN_FOR_VISIT CRV where crv.REASON_VISIT_ID = (
select top 1 ENC_REASON_ID from PAT_ENC_RSN_VISIT ped where fed.pat_enc_csn_id = ped.pat_enc_csn_id)) CC,
   datediff(mi,[TRIAGE_END_DTTM],[ROOMED_DTTM]) TriRoom,
   datediff(mi,[TRIAGE_START_DTTM],[TRIAGE_END_DTTM]) TriStrt_end,
    datediff(mi,[ROOMED_DTTM],fed.ed_disposition_dttm) Room2Disp,
(Select top 1 name from  ZC_SEX AS z_sex where  z_sex.RCPT_MEM_SEX_C = pat.SEX_C) gender

from
f_ed_encounters fed
left outer join DM_ED_Enc ded on fed.pat_enc_csn_id = ded.pat_enc_csn_id
join patient pat on fed.pat_id = pat.pat_id
where fed.adt_arrival_date between @startdt and @enddt and fed.first_emergency_department_ID in('3050047','3050038','3050218') and fed.ed_disposition_c in
(@Dispo)

)
select * into #cte_main from cte_main cm ;

with CTE_UCL as (Select ROW_NUMBER() OVER (PARTITION BY EPT_CSN ORDER BY ucl_id) RK,
[UCL_ID]          ,[CHARGE_FILED_TIME]
      ,[TRIGGERED_DATE]      ,[PATIENT_ID]
      ,[SERVICE_DATE_DT]      ,[EPT_CSN] UCSN
      ,[ACCOUNT_ID]      ,[COVERAGE_ID],ce_coder_id
      ,[PROCEDURE_ID]      ,[DEPARTMENT_ID]
      ,[SERVICE_PROVIDER_ID]      ,[BILLING_PROVIDER_ID]
     ,(select top 1 cee.proc_code FROM clarity_EAP cee where cee.proc_id = ucl.procedure_id) proc_code1
       ,[PROC_DESCRIPTION]      ,[USER_COMMENT]
       ,(Select top 1 vcp.payor_name from dbo.V_CUBE_D_PAYOR VCP where vcp.payor_ID =
       (select top 1 payor_id from coverage COV where  COV.coverage_ID = UCL.coverage_id)) as INS
   FROM [CLARITY_UCL] UCL join #cte_main cm on ucl.EPT_CSN = cm.csnf

    Where PROC_DESCRIPTION
	--like  'HC EM%' or PROC_DESCRIPTION
	like 'PR EM%' --'%PR EMERGENCY%'
     )

select * into #bill from CTE_UCL cu ;

select *, (select top 1 name from clarity_emp cem where cem.user_id = ce_coder_id) Coder, case when FIRST_EMERGENCY_DEPARTMENT_ID = LAST_EMERGENCY_DEPARTMENT_ID then 0 else 1 end as EDtoEDTransfer
,case when first_emergency_department_id = '3050047' then 'TC' when first_emergency_department_id = '3050038' then 'EC'  when first_emergency_department_id = '3050218' then 'JC' else 'oth' end EDsite,
case when  ED_DISPOSITION_C = '3' then 'Admission' when ED_DISPOSITION_C = '10' then 'Observation'  when ED_DISPOSITION_C = '2' then 'Transfer'  when ED_DISPOSITION_C = '4' then 'AMA' when ED_DISPOSITION_C = '8' then
'Expired' else 'Other' end as Dispo
 from (
select  cm2.*,
sum(case when order_type_c in ('28','26') and session_key is not null then 1 else 0 end) as EKGs,
sum(case when order_type_c = '5' and Description like 'XR%' and result_time is not null then 1  else 0 end) as Xrays,
sum(case when order_type_c = '5' and Description like 'CT%' and result_time is not null then 1  else 0 end) as CTs,
sum(case when order_type_c = '5' and Description like 'US%' and result_time is not null then 1  else 0 end) as USs,
sum(case when order_type_c = '7' and result_time is not null then 1  else 0 end) as Labs,
sum(case when order_type_c = '12' then 1 else 0 end) as Cons,

--select top 1 proc_code FROM clarity_EAP cee where cee.proc_id = uc.procedure_id
--order_proc where proc_id = 23740- select * from [CLARITY_UCL] UCL where ept_csn = '72714184'  ce_coder_id 1012308, created_user_id 704588

(Select vall + ', ' as 'data()'  from
(
select
(Select SMRTDTA_ELEM_VALUE + ', ' as 'data()'
from SMRTDTA_ELEM_VALUE SEV where SEV.HLV_ID =SED.HLV_ID  for xml path('') ) vall
  FROM [Clarity].[dbo].[SMRTDTA_ELEM_DATA] SED  INNER JOIN HNO_INFO HI ON HI.NOTE_ID = RECORD_ID_NUMERIC
  where ELEMENT_ID like 'TUHSED#405' AND [CONTEXT_NAME] like 'NOTE' and HI.PAT_ENC_CSN_ID = csnf
) SDDS
 for xml path('')

)  as Res_MDM,

--  + ', ' +
--replace(
(Select vall + ', ' as 'data()'  from
(
select
(Select SMRTDTA_ELEM_VALUE + ', ' as 'data()'
from SMRTDTA_ELEM_VALUE SEV where SEV.HLV_ID =SED.HLV_ID  for xml path('') ) vall
  FROM [Clarity].[dbo].[SMRTDTA_ELEM_DATA] SED  INNER JOIN HNO_INFO HI ON HI.NOTE_ID = RECORD_ID_NUMERIC
where ELEMENT_ID like 'EPIC#4423' AND [CONTEXT_NAME] like 'NOTE' and HI.PAT_ENC_CSN_ID = csnf
) SDD
 for xml path('')

)  as ResAtt_MDM,

(Select vall + ', ' as 'data()'  from
(
select
(Select SMRTDTA_ELEM_VALUE + ', ' as 'data()'
from SMRTDTA_ELEM_VALUE SEV where SEV.HLV_ID =SED.HLV_ID  for xml path('') ) vall
  FROM [Clarity].[dbo].[SMRTDTA_ELEM_DATA] SED  INNER JOIN HNO_INFO HI ON HI.NOTE_ID = RECORD_ID_NUMERIC
  where ELEMENT_ID like 'TUHSED#001' AND [CONTEXT_NAME] like 'NOTE' and HI.PAT_ENC_CSN_ID = csnf
) SDDS
 for xml path('')

)  as FT_HPI,
  LOWER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
 (select top 1 note_text
  from  hno_note_text
  where note_id in((select top 1  note_id
  from  hno_info  where pat_enc_csn_id = csnf and ip_note_type_c = '19'))
   order by LINE )  ,'|',''),';',' '), ' • ',''),'  ',' '),',',' ')) ED_NoteFrst,
   replace(( select tmed + ', ' AS 'data()'
  from (   select tmed from (   select ((SELECT Name from ZC_THERA_CLASS zpc where zpc.THERA_CLASS_C = ff.THERA_CLASS_C)) tMed from (
   select THERA_CLASS_C	    FROM ORDER_MED om  join CLARITY_MEDICATION cme on cme.MEDICATION_ID = om.MEDICATION_ID
   where [PAT_ENC_CSN_ID] = csnf  and  om.ordering_date < ed_departure_dttm) ff ) gg group by tMed ) hh
   FOR XML PATH('') ),'/','-') TherClass,
  (select top 1 om.DESCRIPTION from order_med om join  CLARITY_MEDICATION cm on cm.medication_id  = om.medication_id
where om.pat_enc_csn_id = CSNF and ordering_mode_c = 1 and (PHARM_CLASS_C in('1028','130') or pharm_SUBCLASS_C in('494','488','1704')))   DeaRxs,
 (select top 1 om.DESCRIPTION from order_med om join  CLARITY_MEDICATION cm on cm.medication_id  = om.medication_id
where om.pat_enc_csn_id = CSNf and ordering_mode_c = 2 and (thera_CLASS_C in('41') ))   ABX,
(select top 1 record_id from DM_CHF dc where dc.pat_id = pid) as CHF_reg
,(select top 1 record_id from DM_COPD dc where dc.pat_id = pid) as COPD_reg
,(select top 1 record_id from DM_CKD dc where dc.pat_id = pid) as CKD_reg
,(select top 1 record_id from DM_CKD_Dialysis dc where dc.pat_id = pid) as CKD_HD_reg
,(select top 1 record_id from DM_ASTHMA dc where dc.pat_id = pid) as ASM_reg
,(select top 1 record_id from DM_CAD dc where dc.pat_id = pid) as CAD_reg
,(select top 1 record_id from DM_CANCER_PATIENT dc where dc.pat_id = pid) as CA_reg
,(select top 1 record_id from DM_CANCER_PROBLEM dc where dc.pat_id = pid) as CA_PL_reg
,(select top 1 record_id from DM_DIABETES dc where dc.pat_id = pid) as DM_reg
,(select top 1 record_id from DM_HIV dc where dc.pat_id = pid) as HIV_reg,

REPLACE((SELECT DX_NAME + ', ' AS 'data()'
 FROM            dbo.PAT_ENC_DX INNER JOIN
  dbo.PAT_ENC AS JJ ON dbo.PAT_ENC_DX.PAT_ENC_CSN_ID = JJ.PAT_ENC_CSN_ID INNER JOIN
dbo.CLARITY_EDG ON dbo.PAT_ENC_DX.DX_ID = dbo.CLARITY_EDG.DX_ID
WHERE        (JJ.PAT_ENC_CSN_ID = csnf and DX_ED_YN is not null)
FOR XML PATH('')),'<','<') as DXlist


from (
select pid, csnf,ed_disposition_c,first_emergency_department_ID,last_emergency_department_id, adt_arrival_dttm,ed_disposition_dttm,ed_departure_dttm,MRN,
acuity_level_c,RK,
cu.INS,cu.PROC_DESCRIPTION,cu.proc_code1,cu.BILLING_PROVIDER_ID,cu.SERVICE_PROVIDER_ID,cu.CE_CODER_ID,cu.USER_COMMENT,cu.CHARGE_FILED_TIME,cu.TRIGGERED_DATE,cu.UCL_ID,
[KEY_RESIDENT_ID],
(Select Name from    CLARITY_EMP where  CLARITY_EMP.PROV_ID = KEY_RESIDENT_ID) Keyres,
KEY_ATND_PROV_ID,(Select Name from    CLARITY_EMP where  CLARITY_EMP.PROV_ID = KEY_ATND_PROV_ID) Keyatt,
KEY_MIDLEVEL_ID,(Select Name from    CLARITY_EMP where  CLARITY_EMP.PROV_ID = KEY_MIDLEVEL_ID) Keymid,


roomed_dttm,[TRIAGE_START_DTTM],[TRIAGE_END_DTTM],


 Age_yr, CC, TriRoom,TriStrt_end, Room2Disp, gender
from #cte_main as cm left outer join #bill cu on csnf = cu.UCSN

 ) Cm2
left outer join  order_proc op on csnf = op.pat_enc_Csn_id
where op.order_status_c = '5' and op.order_inst between cm2.adt_arrival_dttm and ed_disposition_dttm

group by

pid, csnf,ed_disposition_c,first_emergency_department_ID,last_emergency_department_id,CE_CODER_ID,adt_arrival_dttm,ed_disposition_dttm,ed_departure_dttm,MRN,
acuity_level_c,[KEY_ATND_PROV_ID],keyatt,[KEY_MIDLEVEL_ID],keymid,[KEY_RESIDENT_ID], keyres,roomed_dttm,[TRIAGE_START_DTTM],[TRIAGE_END_DTTM],
 Age_yr, CC, TriRoom,TriStrt_end, Room2Disp, gender,RK,
INS,PROC_DESCRIPTION,PROC_CODE1,BILLING_PROVIDER_ID,SERVICE_PROVIDER_ID,USER_COMMENT,CHARGE_FILED_TIME,ucl_id,TRIGGERED_DATE
 ) JJJ

where
Proc_code1 in(@proc_code)  and
Keyatt like '%' + @Attending + '%'  and First_Emergency_department_ID in (@EDsite)
select dispp from (
select  '3' as dispp UNION
select  '1' as dispp UNION
select  '20' as dispp UNION
select  '4' as dispp UNION
select  '2' as dispp UNION
select  '8' as dispp UNION
select  '10' as dispp UNION select
'Oth' as dispp ) ff
select proccode from
(select  '99285' as proccode UNION
select  '99284' as proccode UNION
select  '99281' as proccode UNION
select  '99282' as proccode UNION
select  '99283' as proccode ) GGG
select site from (
select  '3050047' as site UNION
select  '3050038' as site UNION
select  '3050218' as site ) as SiteED

----- File: ED_Return_Visit_then_Admission72_SPLIT_NOTESa.rdl -----
--Declare @startdt as datetime  ;
--Declare @enddt as datetime  ;
--Declare @Dep2Arr as integer = '120';
if object_id('tempdb..#tempadm') is not null
drop table #tempadm;

with cte_fed1 as (
select fed1.pat_id pid11, fed1.pat_enc_csn_id csn1,fed1.ADT_ARRIVAL_DTTM  ARR1,fed1.ED_DEPARTURE_DTTM DEPTM1,
fed1.FIRST_ED_ATTEND_PROV_ID ATT1ID,fed1.LAST_ED_ATTEND_PROV_ID AttLastV1,fed1.LAST_EMERGENCY_DEPARTMENT_ID EDlast,
case  when fed1.first_emergency_department_id = '3050047'
then 'TC'  when fed1.first_emergency_department_id = '3050038' then 'EC'
when  fed1.first_Emergency_Department_id = '3050218' then 'JC'
when  fed1.first_Emergency_Department_id = '3070021' then 'CHH'
else 'Oth' end ED1ED,
case  when fed1.last_emergency_department_id = '3050047'
then 'TC'  when fed1.last_emergency_department_id = '3050038' then 'EC'
when  fed1.last_Emergency_Department_id = '3050218' then 'JC'
when  fed1.last_Emergency_Department_id = '3070021' then 'CHH'
else 'Oth' end EDV1LastED

from F_ED_ENCOUNTERS fed1
where fed1.adt_arrival_dttm  between @startdt and @enddt and fed1.ED_DISPOSITION_C in ('1')
AND fed1.first_Emergency_Department_id in ('3050047','3050038','3050218','3070021')
) ,
cte_fed2 as (
select fed2.pat_id pid2, fed2.pat_enc_csn_id csn2,fed2.ADT_ARRIVAL_DTTM ARR2,ED1ED,EDV1LastED,pid11,csn1,DEPTM1,
cf1.EDlast,cf1.ATT1ID,AttLastV1,
case  when fed2.first_emergency_department_id = '3050047'
then 'TC'  when fed2.first_emergency_department_id = '3050038' then 'EC'
when  fed2.first_Emergency_Department_id = '3050218' then 'JC'
when  fed2.first_Emergency_Department_id = '3070021' then 'CHH'
else 'Oth' end ED1EDV2
from F_ED_ENCOUNTERS fed2 join cte_fed1 cf1 on fed2.PAT_ID like cf1.pid11 and fed2.ADT_ARRIVAL_DTTM > cf1.DEPTM1
where fed2.adt_arrival_dttm  between @startdt and dateadd(hh,cast(@HRS as INT),@enddt) and fed2.ED_DISPOSITION_C in ('3','10')
AND fed2.first_Emergency_Department_id in ('3050047','3050038','3050218','3070021')
)
Select * into #tempadm from cte_fed2 cff
where datediff(hh,DEPTM1,ARR2) between 4 and Cast(@HRS as INT);
-------------------
Select *,pat_mrn_id as pid1,
(Select Name from  CLARITY_EMP ce where  CE.PROV_ID = ATT1ID) V1AttFirst,
(Select Name from  CLARITY_EMP ce where  CE.PROV_ID = AttLastV1) V1AttLast,(Select Name from  CLARITY_EMP ce where  CE.PROV_ID =
(Select top 1 fedx.LAST_ED_ATTEND_PROV_ID from f_ed_encounters fedx where fedx.PAT_ENC_CSN_ID = csn2)) V2Att,




   	(Select Notet +  + ', ' AS 'data()' from
	(SELECT note_id,	ntt Notet,len(ntt) note_chunk,
    ROW_NUMBER() OVER (PARTITION BY note_id ORDER BY note_id ) RKF
    FROM (
        SELECT LOWER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(note_text ,'|',''),',',' '), ' • ',''),'  ',' '),',',' ')) NTT,*, ROW_NUMBER() OVER (PARTITION BY LEFT(Note_text,45) ORDER BY note_csn_id DESC ) RK
        FROM hno_note_text
        WHERE note_id IN (
            SELECT TOP 1 note_id
            FROM hno_info
            WHERE pat_enc_csn_id = csn2 AND ip_note_type_c = '4'
        )    ) dd     WHERE RK = 1
		) GG where RKF in('1','2','3','4')
	FOR XML PATH('') )  HNP_NoteLst,


   	(Select Notet +  + ', ' AS 'data()' from
	(SELECT note_id,	ntt Notet,len(ntt) note_chunk,
    ROW_NUMBER() OVER (PARTITION BY note_id ORDER BY note_id ) RKF
    FROM (
        SELECT LOWER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(note_text ,'|',''),',',' '), ' • ',''),'  ',' '),',',' ')) NTT,*, ROW_NUMBER() OVER (PARTITION BY LEFT(Note_text,45) ORDER BY note_csn_id DESC ) RK
        FROM hno_note_text
        WHERE note_id IN (
            SELECT TOP 1 note_id
            FROM hno_info
            WHERE pat_enc_csn_id = csn1 AND ip_note_type_c = '19'
        )    ) dd     WHERE RK = 1
		) GG where RKF in('1','2','3')
	FOR XML PATH('') ) EDv1NoteFront,

		(Select Notet +  + ', ' AS 'data()' from
	(SELECT note_id,	ntt Notet,len(ntt) note_chunk,
    ROW_NUMBER() OVER (PARTITION BY note_id ORDER BY RKN desc ) RKF
    FROM (
        SELECT LOWER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(note_text ,'|',''),',',' '), ' • ',''),'  ',' '),',',' ')) NTT,*,
		 ROW_NUMBER() OVER (PARTITION BY LEFT(Note_text,45) ORDER BY note_csn_id DESC ) RK,
		 ROW_NUMBER() OVER (PARTITION BY note_id ORDER BY note_id ) RKN
        FROM hno_note_text
        WHERE note_id IN (
            SELECT TOP 1 note_id
            FROM hno_info
            WHERE pat_enc_csn_id = csn1 AND ip_note_type_c = '19'
        )    ) dd     WHERE RK = 1
		) GG where RKF in('1','2','3')
	FOR XML PATH('') ) EDv1NoteLast,


   	(Select Notet +  + ', ' AS 'data()' from
	(SELECT note_id,	ntt Notet,len(ntt) note_chunk,
    ROW_NUMBER() OVER (PARTITION BY note_id ORDER BY note_id ) RKF
    FROM (
        SELECT LOWER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(note_text ,'|',''),',',' '), ' • ',''),'  ',' '),',',' ')) NTT,*, ROW_NUMBER() OVER (PARTITION BY LEFT(Note_text,45) ORDER BY note_csn_id DESC ) RK
        FROM hno_note_text
        WHERE note_id IN (
            SELECT TOP 1 note_id
            FROM hno_info
            WHERE pat_enc_csn_id = csn2 AND ip_note_type_c = '19'
        )    ) dd     WHERE RK = 1
		) GG where RKF in('1','2','3','4')
	FOR XML PATH('') )  EDNoteV2

 from (
Select ROW_NUMBER() OVER (PARTITION BY Pid11 ORDER BY DEPTM1) RK,
tadm.*,
(Select Name from  CLARITY_EMP ce where  CE.PROV_ID = dee.KEY_RESIDENT_ID) V1_resident,
(Select Name from  CLARITY_EMP ce where  CE.PROV_ID = dee.KEY_MIDLEVEL_ID) V1_APP,
pat.PAT_MRN_ID,
 (select CRV.REASON_VISIT_NAME DX_NAME from CL_RSN_FOR_VISIT CRV where crv.REASON_VISIT_ID = (
select top 1 ENC_REASON_ID from PAT_ENC_RSN_VISIT ped where csn1 = ped.pat_enc_csn_id)) CC1,
 (select CRV.REASON_VISIT_NAME DX_NAME from CL_RSN_FOR_VISIT CRV where crv.REASON_VISIT_ID = (
select top 1 ENC_REASON_ID from PAT_ENC_RSN_VISIT ped where csn2 = ped.pat_enc_csn_id)) CC2,
   datediff(hh,DEPTM1,ARR2) Bounce_hrs,

(select count(order_proc_id) ords  from order_proc where pat_enc_Csn_id = csn1 and
order_type_c = '5' and  radiology_status_c = '99' and Description like 'CT%') Num_CTsV1

,
(select count(order_proc_id) ords  from order_proc where pat_enc_Csn_id = csn1 and
order_type_c = '12' and  instantiated_time is not null) Num_ConsV1,


 datediff(yy,birth_date,ARR2) as encage,
 (Select top 1 Name from   ZC_SEX zs where zs.INTERNAL_ID = (Select top 1 sex_c from Patient where patient.pat_id = pid11)) gender,
   coalesce( REPLACE((SELECT DX_name + ', ' AS 'data()'
 FROM            dbo.PAT_ENC_DX INNER JOIN
  dbo.PAT_ENC AS JJ ON dbo.PAT_ENC_DX.PAT_ENC_CSN_ID = JJ.PAT_ENC_CSN_ID INNER JOIN
dbo.CLARITY_EDG ON dbo.PAT_ENC_DX.DX_ID = dbo.CLARITY_EDG.DX_ID
WHERE        (JJ.PAT_ENC_CSN_ID = Csn1 )
FOR XML PATH('')),'<','<') ,
     (Select DX_NAME + ' - ' as 'data()'
 from clarity_edg ce
  join HSP_ACCT_DX_LIST hsp_dx on ce.dx_id = hsp_dx.dx_id
  where  hsp_dx.HSP_ACCOUNT_ID = (select top 1 HSP_ACCOUNT_ID from
  HSP_ACCOUNT HSP_ACCOUNT where HSP_ACCOUNT.PRIM_ENC_CSN_ID = csn1
    )    for xml path('') )) DX_1,
	  coalesce( REPLACE((SELECT DX_name + ', ' AS 'data()'
 FROM            dbo.PAT_ENC_DX INNER JOIN
  dbo.PAT_ENC AS JJ ON dbo.PAT_ENC_DX.PAT_ENC_CSN_ID = JJ.PAT_ENC_CSN_ID INNER JOIN
dbo.CLARITY_EDG ON dbo.PAT_ENC_DX.DX_ID = dbo.CLARITY_EDG.DX_ID
WHERE        (JJ.PAT_ENC_CSN_ID = Csn2 )
FOR XML PATH('')),'<','<') ,
     (Select DX_NAME + ' - ' as 'data()'
 from clarity_edg ce
  join HSP_ACCT_DX_LIST hsp_dx on ce.dx_id = hsp_dx.dx_id
  where  hsp_dx.HSP_ACCOUNT_ID = (select top 1 HSP_ACCOUNT_ID from
  HSP_ACCOUNT HSP_ACCOUNT where HSP_ACCOUNT.PRIM_ENC_CSN_ID = csn2
    )    for xml path('') )) DX_2,
	 datediff(dd,peh.HOSP_ADMSN_TIME,coalesce(peh.HOSP_DISCH_TIME,getdate())) Hosp_LOS,
	(Select top 1 Name from ZC_DISCH_DISP zd where zd.disch_disp_c = peh.disch_disp_c) HospDisch
 from #tempadm tadm
join patient pat on pat.pat_id = pid11
join DM_ED_ENC dee on dee.pat_enc_Csn_id = csn1
join pat_enc_hsp peh on peh.pat_enc_csn_id = csn2
) DD

----- File: APP_Delay_Result_Notes_Last_Month22.rdl -----
SELECT
    csn,
    pat_mrn_id AS pat_id,
    Month_Day,
    provider_name,
    Study,
    EDSite,
    RFU
FROM (
    SELECT
        pat_id,
        csn,
        FORMAT(ddate, 'yyyy-MM-dd') AS Month_Day,
        provider_name,
        'Lab_IB' AS Study,
        'Result_Follow-Ups' AS RFU,
        EDSite
    FROM (
        SELECT
            fed.pat_id,
            fed.pat_enc_csn_id AS csn,
            hin.note_id,
            cls.prov_type,
            cls.Prov_name AS provider_name,
            CASE
                WHEN fed.first_emergency_department_id = '3050047' THEN 'TC'
                WHEN fed.first_emergency_department_id = '3050038' THEN 'EC'
                WHEN fed.first_emergency_department_id = '3050218' THEN 'JC'
                ELSE 'Oth'
            END AS EDSite,
            fed.ED_Departure_dttm,
            create_instant_dttm AS ddate,
            fed.first_emergency_department_id
        FROM
            f_ed_encounters fed
        JOIN
            hno_info hin ON hin.pat_enc_csn_id = fed.pat_enc_csn_id
                         AND hin.ip_note_type_c = '77'
        JOIN
            clarity_ser cls ON cls.prov_id = hin.current_author_id
        WHERE
            create_instant_dttm BETWEEN  CAST(@StartDate AS DATE) AND CAST(@StopDate AS DATE)
            AND fed.first_emergency_department_id IN ('3050047', '3050038', '3050218', '3070021')
            AND cls.prov_type IN ('Physician Assistant', 'Nurse Practitioner')
    ) AS RTR
    UNION
    SELECT
        pat_id,
        COALESCE(csnE, csnT) AS csn,
        FORMAT(ddate, 'yyyy-MM-dd') AS Month_Day,
        provider_name,
        Study,
        'Result_Follow-Ups' AS RFU,
        'NA' AS EDSite
    FROM (
        SELECT
            usid,
            provider_name,
            Study,
            pat_id,
            contact_date AS ddate,
            MAX(csn3) AS csnE,
            MAX(csn70) AS csnT
        FROM (
            SELECT DISTINCT
                ifm.entry_user_id AS usid,
                COALESCE(cee.Name, css.prov_name) AS provider_name,
                CASE
                    WHEN ifm.FLO_MEAS_ID = '33289' THEN ifm.meas_value ELSE 'NA'
                END + ', ' +
                CASE
                    WHEN ifm.FLO_MEAS_ID = '33347' THEN ifm.meas_value ELSE 'NA'
                END AS Study,
                pe3.pat_id,
                pe3.contact_date,
                CASE
                    WHEN pe3.enc_type_c = '70' THEN pe3.pat_enc_csn_id
                END AS csn70,
                CASE
                    WHEN pe3.enc_type_c = '3' THEN pe3.pat_enc_csn_id
                END AS csn3
            FROM
                pat_enc AS pe3
            JOIN
                ip_flwsht_rec AS ifr ON pe3.inpatient_data_id = ifr.inpatient_data_id
            JOIN
                ip_flwsht_meas AS ifm ON ifr.fsd_id = ifm.fsd_id
                                    AND ifm.FLO_MEAS_ID IN ('33347', '33289')
            LEFT JOIN
                CLARITY_EMP cee ON cee.USER_ID = ifm.entry_user_id
            LEFT JOIN
                clarity_SER css ON cee.prov_id = css.prov_id
            WHERE
                pe3.enc_type_c IN ('70', '3')
                AND pe3.contact_date BETWEEN  CAST(@StartDate AS DATE) AND CAST(@StopDate AS DATE)
                AND css.prov_type IN ('Physician Assistant', 'Nurse Practitioner')
        ) AS PPP
        GROUP BY
            usid,
            provider_name,
            Study,
            pat_id,
            contact_date
    ) AS QQQ
) AS PRP
JOIN
    patient AS pat ON pat.pat_id = PRP.pat_id
ORDER BY
    provider_name,
    Month_Day;

----- File: APP_Delay_Result_Notes_Yesterday22.rdl -----
SELECT
    csn,
    pat_mrn_id AS pat_id,
    Month_Day,
    provider_name,
    Study,
    EDSite,
    RFU
FROM (
    SELECT
        pat_id,
        csn,
        FORMAT(ddate, 'yyyy-MM-dd') AS Month_Day,
        provider_name,
        'Lab_IB' AS Study,
        'Result_Follow-Ups' AS RFU,
        EDSite
    FROM (
        SELECT
            fed.pat_id,
            fed.pat_enc_csn_id AS csn,
            hin.note_id,
            cls.prov_type,
            cls.Prov_name AS provider_name,
            CASE
                WHEN fed.first_emergency_department_id = '3050047' THEN 'TC'
                WHEN fed.first_emergency_department_id = '3050038' THEN 'EC'
                WHEN fed.first_emergency_department_id = '3050218' THEN 'JC'
                ELSE 'Oth'
            END AS EDSite,
            fed.ED_Departure_dttm,
            create_instant_dttm AS ddate,
            fed.first_emergency_department_id
        FROM
            f_ed_encounters fed
        JOIN
            hno_info hin ON hin.pat_enc_csn_id = fed.pat_enc_csn_id
                         AND hin.ip_note_type_c = '77'
        JOIN
            clarity_ser cls ON cls.prov_id = hin.current_author_id
        WHERE
            create_instant_dttm BETWEEN CAST(DATEADD(DAY, -2, GETDATE()) AS DATE) AND CAST(GETDATE() AS DATE)
            AND fed.first_emergency_department_id IN ('3050047', '3050038', '3050218', '3070021')
            AND cls.prov_type IN ('Physician Assistant', 'Nurse Practitioner')
    ) AS RTR
    UNION
    SELECT
        pat_id,
        COALESCE(csnE, csnT) AS csn,
        FORMAT(ddate, 'yyyy-MM-dd') AS Month_Day,
        provider_name,
        Study,
        'Result_Follow-Ups' AS RFU,
        'NA' AS EDSite
    FROM (
        SELECT
            usid,
            provider_name,
            Study,
            pat_id,
            contact_date AS ddate,
            MAX(csn3) AS csnE,
            MAX(csn70) AS csnT
        FROM (
            SELECT DISTINCT
                ifm.entry_user_id AS usid,
                COALESCE(cee.Name, css.prov_name) AS provider_name,
                CASE
                    WHEN ifm.FLO_MEAS_ID = '33289' THEN ifm.meas_value ELSE 'NA'
                END + ', ' +
                CASE
                    WHEN ifm.FLO_MEAS_ID = '33347' THEN ifm.meas_value ELSE 'NA'
                END AS Study,
                pe3.pat_id,
                pe3.contact_date,
                CASE
                    WHEN pe3.enc_type_c = '70' THEN pe3.pat_enc_csn_id
                END AS csn70,
                CASE
                    WHEN pe3.enc_type_c = '3' THEN pe3.pat_enc_csn_id
                END AS csn3
            FROM
                pat_enc AS pe3
            JOIN
                ip_flwsht_rec AS ifr ON pe3.inpatient_data_id = ifr.inpatient_data_id
            JOIN
                ip_flwsht_meas AS ifm ON ifr.fsd_id = ifm.fsd_id
                                    AND ifm.FLO_MEAS_ID IN ('33347', '33289')
            LEFT JOIN
                CLARITY_EMP cee ON cee.USER_ID = ifm.entry_user_id
            LEFT JOIN
                clarity_SER css ON cee.prov_id = css.prov_id
            WHERE
                pe3.enc_type_c IN ('70', '3')
                AND pe3.contact_date BETWEEN  CAST(DATEADD(DAY, -2, GETDATE()) AS DATE) AND CAST(GETDATE() AS DATE)
                AND css.prov_type IN ('Physician Assistant', 'Nurse Practitioner')
        ) AS PPP
        GROUP BY
            usid,
            provider_name,
            Study,
            pat_id,
            contact_date
    ) AS QQQ
) AS PRP
JOIN
    patient AS pat ON pat.pat_id = PRP.pat_id
ORDER BY
    provider_name,
    Month_Day;


----- File: Note_Similarity_Audit.rdl -----
  select [NOTE_ID]      ,[CURRENT_AUTHOR_ID]
      ,[similarity]
      ,[csnf]      ,[pidf]
      ,[EDsite]      ,[prov_type]
      ,[Note_author]      ,[HOSP_ADMSN_TIME]
      ,[LOSdays]      ,[SVC]
      ,[dyy]      ,[CREATE_INSTANT_DTTM]
      ,[rk]      ,[rkd]      ,[notes]
  FROM [IP_REPORTING].[dbo].[tbl_aDF_cutNpaste1c] cp
 join
(select csnf csnkeep ,CURRENT_AUTHOR_ID CPauth from (
SELECT TOP 11000 max(similarity) mxsim ,csnf
 ,CURRENT_AUTHOR_ID from [IP_REPORTING].[dbo].[tbl_aDF_cutNpaste1c] cp1c
  group by  csnf,CURRENT_AUTHOR_ID) gg where mxsim > 59)
vwcp on cp.csnf = vwcp.csnkeep and cp.current_author_id = vwcp.CPauth
where len(notes) > 188 and prov_type in ('1','113','6','9')
 order by cp.csnf,cp.current_author_id,rkd

----- File: JC2FCC.rdl -----
if object_id('tempdb..#cte_adt2') is not null
  drop table #cte_adt2;
if object_id('tempdb..#cte_lrr_pivot') is not null
   drop table #cte_lrr_pivot ;
   if object_id('tempdb..#main') is not null
   drop table #main;
/*
with CTE_ADM as (
SELECT  fed.PAT_ENC_CSN_ID csn, (SELECT pat_name from PATIENT pat where pat.pat_id = peh.pat_id) Name,peh.pat_id pidd,
(SELECT pat_mrn_id from PATIENT pat where pat.pat_id = peh.pat_id) MRN
from F_ED_ENCOUNTERS fed join pat_enc_hsp peh on peh.pat_enc_csn_id = fed.pat_enc_csn_id
 where fed.ADT_ARRIVAL_DTTM between @START and @END and fed.FIRST_EMERGENCY_DEPARTMENT_ID = '3050218' and
 fed.ED_DISPOSITION_C in('2') and  hospital_area_Id = '10153' )
*/
WITH CTE_ADM as (
SELECT REPLACE(REPLACE(CL1.LOC_NAME, ' PARENT LOCATION', ''), ' REV LOCATION', '') OUT_LOC,
       CA1.EVENT_ID,
       CD1.DEPT_ABBREVIATION OUT_DEPT,
       COALESCE(PEH1.ED_DEPARTURE_TIME, PEH1.HOSP_DISCH_TIME) ENC_OUT_TIME,
       CA1.PAT_ENC_CSN_ID OUT_CSN,
       ZED.NAME ED_DISPOSTION,
       REPLACE(REPLACE(CL2.LOC_NAME, ' PARENT LOCATION', ''), ' REV LOCATION', '') IN_LOC,
	   CD2.DEPT_ABBREVIATION IN_DEPT,
	   CA2.EFFECTIVE_TIME ENC_IN_TIME,
	   CA2.PAT_ENC_CSN_ID IN_CSN,

       ROW_NUMBER() OVER (PARTITION BY CA1.PAT_ENC_CSN_ID
                          ORDER BY CA1.EFFECTIVE_TIME) RK,
						  (SELECT pat_name from PATIENT pat where pat.pat_id = peh1.pat_id) Name,PEH1.pat_id pid,
(SELECT pat_mrn_id from PATIENT pat where pat.pat_id = peh1.pat_id) MRN, fed.ADT_ARRIVAL_DTTM,fed.ED_DISPOSITION_DTTM,fed.ED_DEPARTURE_DTTM,dee.TRIAGE_END_DTTM,dee.roomed_dttm,
dee.PROV_FIRST_SEEN_DTTM
,datediff(mi,fed.ADT_ARRIVAL_DTTM,fed.ED_DISPOSITION_DTTM) Arr2Disp,
datediff(mi,fed.ADT_ARRIVAL_DTTM,fed.ED_Departure_DTTM) Arr2Dep,
datediff(mi,roomed_DTTM,fed.ED_DISPOSITION_DTTM) Rm2Disp,
datediff(mi,fed.ED_DISPOSITION_DTTM,fed.ED_DEPARTURE_DTTM) Disp2Dep,
datediff(mi,triage_end_DTTM,roomed_DTTM) Tri2Room,
datediff(mi,roomed_DTTM,dee.PROV_FIRST_SEEN_DTTM) Room2Prov,

(select top 1 ORDER_INST from order_proc op where op.proc_id = '118289' and op.pat_enc_csn_id = fed.PAT_ENC_CSN_ID and op.DISPLAY_NAME like '%FCCC%'
) ConsTech


  FROM CLARITY..PAT_ENC_HSP PEH1

          JOIN CLARITY..ZC_ED_DISPOSITION ZED ON ZED.ED_DISPOSITION_C = PEH1.ED_DISPOSITION_C -- Get ED Disposition

          JOIN CLARITY..CLARITY_ADT CA1 ON CA1.PAT_ENC_CSN_ID = PEH1.PAT_ENC_CSN_ID

                                       AND CA1.EVENT_TYPE_C IN (2, 4) -- Discharge Event or Transfer Out Event

                                       AND CA1.EVENT_SUBTYPE_C <> 2 -- Not Canceled Event

                                       AND NOT EXISTS (SELECT 'x'  -- Verify that this is the last ADT event for this Discharge or Transfer Out encounter

                                                         FROM CLARITY..CLARITY_ADT CA3

                                                        WHERE CA3.PAT_ENC_CSN_ID = CA1.PAT_ENC_CSN_ID

                                                          AND CA3.EVENT_ID > CA1.EVENT_ID)

             JOIN CLARITY..CLARITY_DEP CD1 ON CD1.DEPARTMENT_ID = CA1.DEPARTMENT_ID

--                                          AND CD1.DEPARTMENT_ID = 3050218 -- JEANES ED

                JOIN CLARITY..CLARITY_LOC CL1 ON CL1.LOC_ID = CD1.REV_LOC_ID -- Location of Discharge or Transfer Out

             JOIN CLARITY..CLARITY_ADT CA2 ON CA2.PAT_ID = CA1.PAT_ID -- Same Patient that was either Discharged or Transferred

                                          AND FLOOR(CA2.PAT_ENC_DATE_REAL) IN (FLOOR(CA1.PAT_ENC_DATE_REAL), FLOOR(CA1.PAT_ENC_DATE_REAL) + 1)  -- make sure that it's the same or next day

                                          AND CA2.PAT_ENC_CSN_ID <> CA1.PAT_ENC_CSN_ID -- Not the same Encounter as the prior one

                                          AND CA2.EVENT_TYPE_C IN (1, 3) -- Admit Event or Transfer In Event

                                          AND CA2.EVENT_SUBTYPE_C <> 2 -- Not Canceled event

                                          AND NOT EXISTS (SELECT 'x'  -- Verify that this is the first ADT Event for this Admit or Transfer In Encounter

                                                            FROM CLARITY..CLARITY_ADT CA4

                                                           WHERE CA4.PAT_ENC_CSN_ID = CA2.PAT_ENC_CSN_ID

                                                             AND CA4.EVENT_ID < CA2.EVENT_ID)

                JOIN CLARITY..CLARITY_DEP CD2 ON CD2.DEPARTMENT_ID = CA2.DEPARTMENT_ID     AND CD2.REV_LOC_ID <> CD1.REV_LOC_ID -- Ensure that it is a Different Location than the first Encounter
                   JOIN CLARITY..CLARITY_LOC CL2 ON CL2.LOC_ID = CD2.REV_LOC_ID
				   left outer join CLARITY..F_ED_ENCOUNTERS fed on peh1.pat_enc_csn_id = fed.pat_enc_csn_id
				   left outer join DM_ED_ENC dee on fed.pat_enc_csn_id = dee.pat_enc_csn_id
WHERE PEH1.ED_DISPOSITION_C = '2' and PEH1.ADT_ARRIVAL_TIME between @START and @END and fed.FIRST_EMERGENCY_DEPARTMENT_ID = '3050218'
)

select * ,datepart(yy,adt_arrival_dttm) yyy,datepart(mm,adt_arrival_dttm) mmm,datepart(d,adt_arrival_dttm) ddd,
coalesce(ED_Dx,FCCC_Dx) DX
from (
 select top 10000 ma.*, fed.ed_disposition_c dispadm1, fed.acuity_level_c esiadm1,fed.ed_departure_dttm deptime,

 (select top 1 zps.name from ZC_PAT_SERVICE ZPS where (Select top 1 pehf.hosp_serv_C from pat_enc_hsp pehf where pehf.pat_enc_csn_id = IN_CSN) = zps.HOSP_SERV_C ) FCCC_HospService,

(Select top 1 name from ZC_SEX AS z_sex
 where  z_sex.RCPT_MEM_SEX_C = pat.SEX_C) gender,

(SELECT        TOP (1) clarity..V_CUBE_D_PAYOR.Financial_Class
  FROM            clarity..PAT_ACCT_CVG INNER JOIN
  clarity..V_CUBE_D_PAYOR ON clarity..PAT_ACCT_CVG.PAYOR_ID = clarity..V_CUBE_D_PAYOR.PAYOR_ID
   WHERE        (clarity..PAT_ACCT_CVG.PAT_ID = peh.pat_id)
     ORDER BY clarity..PAT_ACCT_CVG.LINE DESC) AS INS,
	 (select top 1 CRV.REASON_VISIT_NAME from CL_RSN_FOR_VISIT CRV where crv.REASON_VISIT_ID =
	 (select top 1 ENC_REASON_ID from clarity..PAT_ENC_RSN_VISIT ped where OUT_CSN = ped.pat_enc_csn_id)) ED_CC,
  (Select top 1 dx_name from clarity..pat_enc_dx ped join clarity..clarity_EDG ce on ped.dx_id = ce.dx_id
where  ped.pat_enc_csn_id = OUT_CSN ) as ED_Dx,
  (Select dx_name + ', ' AS 'data()' from clarity..pat_enc_dx ped join clarity..clarity_EDG ce on ped.dx_id = ce.dx_id
where  ped.pat_enc_csn_id = IN_CSN FOR XML PATH('') ) FCCC_DX,
datediff(yy,pat.birth_date,fed.ED_DEPARTURE_DTTM) ageyrs

  from cte_adm ma join pat_enc_hsp peh on peh.pat_enc_csn_id = out_csn
  join f_ed_encounters fed on fed.pat_enc_csn_id = out_csn
  join clarity..patient pat on peh.pat_id = pat.pat_id
) PPPP

----- File: TUH_EH_Daily_Attending_Counts_EpicTOFIXa.rdl -----
SELECT        CASE WHEN SITE LIKE '%EH%' THEN SITE
WHEN SITE LIKE '%JH%' THEN SITE ELSE '.TUH ED' END AS SITE, PRO, Expr1a, SumPACa, SumResa, Room2Doc, AvgAdmTm, AVGDCTm, CntAdm5hr, CntDC4,
                         Expr1a - SumPACa AS ATTnoPA
FROM            dbo.View_1bil6pm
WHERE        (Expr1a > 6) AND (SITE LIKE 'TUH ED') OR
(Expr1a > 5) AND (SITE LIKE 'EH ED') OR
                      (Expr1a > 4) AND (SITE LIKE 'JH ED')

----- File: JC_HCVa.rdl -----
declare @startdt as datetime = dateadd(mm,-2,getdate()) ;--'2/11/2023' ;
declare @enddt as datetime = dateadd(hh,-5,getdate()) ; --'2/19/2023' ;
if object_id('tempdb..#allJH') is not null
   drop table #allJH;
if object_id('tempdb..#HCVord') is not null
   drop table #HCVord;

with  cte_base as (select  department_id, peh1.hospital_AREA_ID,peh1.ED_DISPOSITION_C dispo,
 peh1.pat_id pid, pat_enc_csn_id csn, peh1.HOSP_ADMSN_TIME, hosp_disch_time,disch_disp_c,peh1.ADT_PAT_CLASS_C,

(select top 1 zps.name from ZC_PAT_SERVICE ZPS where peh1.HOSP_SERV_C = zps.HOSP_SERV_C ) HServ,
(select top 1 department_name from clarity_dep cd where cd.department_id = peh1.DEPARTMENT_ID) depname,
(select first_emergency_department_id from f_ed_encounters fed where fed.pat_enc_csn_id = peh1.pat_enc_csn_id) F_ED

from
pat_enc_hsp peh1 where peh1.HOSP_ADMSN_TIME  between  @startdt and @enddt and peh1.hospital_AREA_ID = '10153'

)
select * into #allJH from cte_base;

with cte_HCVord as (
select op.ORDER_PROC_ID,op.ORDER_INST,op.PAT_ENC_CSN_ID csno,op.RESULT_TIME restm from Order_proc op where proc_id in(64768,74310,74426,74517,77136,73361,81334,115415,
115447,72422,64449,64703,100852,80837,80867,118664,75412,75420,75422,75447,75672,75751,75765,75836,82707,87786,191062,191987,109044,55679,55706,56802,91231,111006,72340,114763,135008)
and order_status_c <> 4 and op.RESULT_TIME is not null and op.ORDER_INST between @startdt and @enddt
)

select * into #HCVord from cte_HCVord
;
select *,
case when dispo in('10','3') then 'Admission' when dispo = '1' then 'ED_Discharge' else 'Other' end ED_Dispo

 from (
select *, (select top 1 PAT_MRN_ID from PATIENT where patient.pat_id = pid) MRN,
(select top 1 SSN from PATIENT where patient.pat_id = pid) SSN,
datepart(yy,HOSP_ADMSN_TIME) Adm_yr,datepart(mm,HOSP_ADMSN_TIME) Adm_month,
(select top 1 ord_value from clarity..order_results orr where orr.ORDER_PROC_ID = opi) res1	,
(select top 1 ord_value from clarity..order_results orr2 where
orr2.PAT_ENC_CSN_ID = csn and orr2.component_ID = 2817) res2817,
	(select top 1 ord_value from clarity..order_results orr2 where
orr2.PAT_ENC_CSN_ID = csn and orr2.component_ID = 1000034) resHCV_PCR,
(select top 1 ord_value from clarity..order_results orr2 where
orr2.PAT_ENC_CSN_ID = csn and orr2.component_ID = 1000035) resHcCV_PCR

,case when jjj.restm > coalesce(HOSP_DISCH_TIME,Hosp_Admsn_time) then 1 else 0 end ResAfterDC,
case when jjj.restm between dateadd(d,-12,getdate()) and getdate() then 1 else 0 end as rest1week
 from (
select AJH.*, cvo.ORDER_PROC_ID opi,cvo.restm from #allJH AJH join #HCVord CVO ON ajh.csn = cvo.csno
) JJJ	) HCV
where res1 like 'React%' and LEN(res2817) >0 and rest1week = 1

----- File: ED_ER_Intersects.rdl -----
WITH PatientEncounters AS (
    SELECT
        fed.PAT_ENC_CSN_ID,
        fed.PAT_ID,
        fed.adt_Arrival_dttm,
        dee.roomed_dttm,
        fed.ED_DEPARTURE_DTTM,
        fed.FIRST_EMERGENCY_DEPARTMENT_ID AS Enc_ED,
        DATEADD(HOUR, -12, fed.adt_Arrival_dttm) AS Lookback_Time,
        COALESCE(dee.roomed_dttm, fed.ED_DEPARTURE_DTTM) AS End_Time
    FROM
        f_ed_encounters fed
    JOIN
        dm_ed_enc dee ON dee.pat_enc_Csn_id = fed.pat_enc_Csn_id
    WHERE
        fed.PAT_ID = (select top 1 pat_id from patient pat where pat.pat_id = fed.pat_id and pat.pat_mrn_id = @MRN)
        AND fed.adt_Arrival_dttm between @SearchStart and @SearchEnd
)

Select ID_Find.*, pat.pat_mrn_id, pat.PAT_NAME, pat.HOME_PHONE from (

SELECT
    pe.PAT_ENC_CSN_ID AS Target_Enc_CSN_ID,
    pe.PAT_ID AS Target_PAT_ID,
	pe. Enc_ED,
    pe.adt_Arrival_dttm AS Target_Arrival,
    pe.roomed_dttm AS Target_Roomed,
    pe.ED_DEPARTURE_DTTM AS Target_Departure,
    fed.PAT_ENC_CSN_ID AS Overlap_Enc_CSN_ID,
    fed.PAT_ID AS Overlap_PAT_ID,
    fed.adt_Arrival_dttm AS Overlap_Arrival,
    fed.ed_disposition_c AS Overlap_Disposition,
    fed.ED_DEPARTURE_DTTM AS Overlap_Departure,
    dee.ROOMED_DTTM AS Overlap_Roomed
FROM
    PatientEncounters pe
JOIN f_ed_encounters fed ON 1 = 1 --pe.PAT_ID = fed.PAT_ID
JOIN    dm_ed_enc dee ON dee.pat_enc_Csn_id = fed.pat_enc_Csn_id
WHERE
    -- Only consider encounters at the same department as the target encounter
    pe.Enc_ED = fed.FIRST_EMERGENCY_DEPARTMENT_ID

    -- Exclude the target encounter itself
    --AND
	--fed.PAT_ENC_CSN_ID <> pe.PAT_ENC_CSN_ID

    -- Define Overlap Conditions using COALESCE for end times
    AND (
        -- Condition 1: Arrived within the 8-hour lookback period and was still in the waiting room at target's arrival
        (fed.adt_Arrival_dttm BETWEEN pe.Lookback_Time AND pe.adt_Arrival_dttm
         AND COALESCE(dee.roomed_dttm, fed.ED_DEPARTURE_DTTM) > pe.adt_Arrival_dttm)

        OR

        -- Condition 2: Arrived after the target but overlapped in waiting room during target's period
        (fed.adt_Arrival_dttm > pe.adt_Arrival_dttm
         AND fed.adt_Arrival_dttm <= pe.End_Time
         AND COALESCE(dee.roomed_dttm, fed.ED_DEPARTURE_DTTM) >= pe.adt_Arrival_dttm)
    )
) ID_FIND
	join patient pat on pat.pat_id =  Overlap_PAT_ID

----- File: Wet_PI_APP.rdl -----
Select * from (Select *,
(SELECT NAME from CLARITY_EMP where user_id = usid) APP
 from (
SELECT ORDER_PROC_ID opi,op.PAT_ID pid,op.PAT_ENC_CSN_ID csn
      ,op.DESCRIPTION xr  ,COALESCE((SELECT top 1 wet_reads_c wr
  FROM Clarity..ORDER_STATUS os where order_id = op.ORDER_PROC_ID
  order by wet_reads_c desc),0) WetRd
        ,ORD_CREATR_USER_ID  usid
      --,ORDER_STATUS_C ,RADIOLOGY_STATUS_C
        ,Datepart(mm,ORDER_INST) mmonth      --,DISPLAY_NAME      ,ORDER_TIME      ,RESULT_TIME
   ,Datepart(yy,ORDER_INST) yyear,pat_mrn_id mrn
  FROM Clarity..ORDER_PROC op
  join F_ED_ENCOUNTERS fed on fed.pat_enc_csn_id = op.pat_enc_csn_id
  join patient pat on pat.pat_id = fed.pat_id

  where ORDER_TYPE_C = 5 and fed.ed_disposition_c = 1 AND
   ORDER_STATUS_C = 5 and   (result_time is not null or Radiology_Status_c = '99')
 AND ORD_CREATR_USER_ID IN((select USER_ID  from clarity_emp where name like 'LAARZ, JEFFREY'
 or name like 'Cain, Per%' or name like 'Coupet, M%'
or name like 'Folk, An%'	  or name like 'Jones, Melor%'   or name like 'Konson, E%'  or name like 'Shuker, M%'
or name like 'Mathew, Phil%' or name like 'Karas, R%'		 or name like 'Washington, A%'
or name like 'Winn, Mich%'		 or name like 'Wolsenholme, D%' ))
AND op.Order_inst between @Start and @End ) APP
where xr like 'XR%') WETT where APP like '%' + @APP + '%'

----- File: CHH_ROOM_OCCUP_MN_MNperHr.rdl -----
DECLARE @STDT as datetime = dateadd(d,-1,@EVALDT); --'8/17/2020' ; --to get 1 day results from 1 day after this
DECLARE @ENDDT as datetime =  dateadd(d,1,@EVALDT) ;--'8/19/2020' ;

 IF OBJECT_ID('TEMPDB..#rmmap') IS NOT NULL
      DROP TABLE #rmmap;
 IF OBJECT_ID('TEMPDB..#tempF') IS NOT NULL
      DROP TABLE #tempf;
	   IF OBJECT_ID('TEMPDB..#WR') IS NOT NULL
      DROP TABLE #WR;
select count(bed_csn_id) cnt,room_id,Bed_id,rm
into #rmmap
from (
select ca.room_id, Ca.bed_id,ca.BED_CSN_ID,(select top 1 cr.Room_name
from  clarity..clarity_rom cr where  ca.room_id = cr.room_id) rm
  FROM [Clarity].[dbo].clarity_adt ca

  where ca.department_id = '3070021' and effective_time between dateadd(mm,-3,@EVALDT) and dateadd(d,-1,@EVALDT)
) dd --where room_id in(@ROOM)
group by room_id,Bed_id,rm

order by rm
;

with cte_room as (select room_csn_id
                    from clarity..clarity_rom
                   where room_id in((select room_id from #rmmap where
   case when rm like 'Dis%' then 0 else (case when rm like 'W%' then 0 else (case when rm IN('RH01','RH02') then 1 else (case when rm like 'OT%' then 0 else (case when rm like 'CO%' then 0 else (case when rm like '%H%' then 0 else (case when rm like '%34%' then 0 else 1 end) end) end) end) end) end) end = 1  ))

),

cte_2 as (
 select
 ROW_NUMBER() OVER (PARTITION BY ca.PAT_ENC_CSN_ID ORDER BY min(ca.effective_time)) RK,
 ca.pat_enc_csn_id PAT_ENC_CSN_ID,ca.ROOM_ID,
                         min(ca.effective_time) REAL_BED_TIME
		   from clarity..clarity_adt ca left outer join clarity..clarity_adt ca2 on ca2.pat_enc_csn_id = ca.pat_enc_csn_id
          and ca2.event_type_c = 1    and ca2.event_subtype_c <> 2
		  and exists (select 'x' from cte_room cr2 where cr2.room_csn_id = ca2.room_csn_id)
      where ca.effective_time between @STDT and @ENDDT
                    --and ca.event_type_c in (1, 3)
                    and ca.event_subtype_c <> 2
                    and exists (select 'x' from cte_room cr where cr.room_csn_id = ca.room_csn_id)
         group by ca.pat_enc_csn_id,ca.effective_time,ca.room_id


			)

select
ROW_NUMBER() OVER (PARTITION BY Room ORDER BY mnRmTm) RKRM,
COALESCE((case when datepart(dd,mnRmTm) < coalesce(datepart(d,mxRmTm),datepart(d,mnRmTm)) then datediff(mi,CAST(mxRmTm as DATE),mxRmTm) else null  end),DfRmTm) as DayRoomTm,
--case when datepart(dd,mnRmTm) < coalesce(datepart(d,mxRmTm),datepart(d,mnRmTm)) then datediff(mi,CAST(mxRmTm as DATE),mxRmTm) else null  end as CrossedPrevDay,
--case when datepart(dd,mxRmTm) < datepart(d,CAST(mxRmTm as DATE)) then datediff(mi,dateadd(d,1,CAST(mxRmTm as DATE)),mxRmtm) else 0  end as CrossedNextDay,
pat_enc_csn_id, Room, rmMnd,rmMnHr,rmMxd,rmMxHr,esi,
case when ed_disposition_c in('3','10','4') then 'Disp' else 'Disp' end as ed_disposition_c,

case
when datediff(mi,mnRmTm,dateadd(hh,0,@EVALDT)) > 0  and mxRmTm > dateadd(hh,1,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,0,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,0,@EVALDT) and dateadd(hh,1,@EVALDT) then datediff(mi,dateadd(hh,0,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,0,@EVALDT) and dateadd(hh,1,@EVALDT) and mxRmTm between dateadd(hh,0,@EVALDT) and dateadd(hh,1,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,0,@EVALDT) and dateadd(hh,1,@EVALDT) and mxRmTm > dateadd(hh,1,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,1,@EVALDT))
else 0 end as RmOcc_MN_1aT

,
case
when datediff(mi,mnRmTm,dateadd(hh,1,@EVALDT)) > 0  and mxRmTm > dateadd(hh,2,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,1,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,1,@EVALDT) and dateadd(hh,2,@EVALDT) then datediff(mi,dateadd(hh,1,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,1,@EVALDT) and dateadd(hh,2,@EVALDT) and mxRmTm between dateadd(hh,1,@EVALDT) and dateadd(hh,2,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,1,@EVALDT) and dateadd(hh,2,@EVALDT) and mxRmTm > dateadd(hh,2,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,2,@EVALDT))
else 0 end as RmOcc_1aT_2aT

,
case
when datediff(mi,mnRmTm,dateadd(hh,2,@EVALDT)) > 0  and mxRmTm > dateadd(hh,3,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,2,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,2,@EVALDT) and dateadd(hh,3,@EVALDT) then datediff(mi,dateadd(hh,2,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,2,@EVALDT) and dateadd(hh,3,@EVALDT) and mxRmTm between dateadd(hh,2,@EVALDT) and dateadd(hh,3,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,2,@EVALDT) and dateadd(hh,3,@EVALDT) and mxRmTm > dateadd(hh,3,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,3,@EVALDT))
else 0 end as RmOcc_2aT_3aT

,
case
when datediff(mi,mnRmTm,dateadd(hh,3,@EVALDT)) > 0  and mxRmTm > dateadd(hh,4,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,3,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,3,@EVALDT) and dateadd(hh,4,@EVALDT) then datediff(mi,dateadd(hh,3,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,3,@EVALDT) and dateadd(hh,4,@EVALDT) and mxRmTm between dateadd(hh,3,@EVALDT) and dateadd(hh,4,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,3,@EVALDT) and dateadd(hh,4,@EVALDT) and mxRmTm > dateadd(hh,4,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,4,@EVALDT))
else 0 end as RmOcc_3aT_4aT

,
case
when datediff(mi,mnRmTm,dateadd(hh,4,@EVALDT)) > 0  and mxRmTm > dateadd(hh,5,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,4,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,4,@EVALDT) and dateadd(hh,5,@EVALDT) then datediff(mi,dateadd(hh,4,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,4,@EVALDT) and dateadd(hh,5,@EVALDT) and mxRmTm between dateadd(hh,4,@EVALDT) and dateadd(hh,5,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,4,@EVALDT) and dateadd(hh,5,@EVALDT) and mxRmTm > dateadd(hh,5,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,5,@EVALDT))
else 0 end as RmOcc_4aT_5T

,
case
when datediff(mi,mnRmTm,dateadd(hh,5,@EVALDT)) > 0  and mxRmTm > dateadd(hh,6,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,5,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,5,@EVALDT) and dateadd(hh,6,@EVALDT) then datediff(mi,dateadd(hh,5,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,5,@EVALDT) and dateadd(hh,6,@EVALDT) and mxRmTm between dateadd(hh,5,@EVALDT) and dateadd(hh,6,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,5,@EVALDT) and dateadd(hh,6,@EVALDT) and mxRmTm > dateadd(hh,6,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,6,@EVALDT))
else 0 end as RmOcc_5aT_6T

,
case
when datediff(mi,mnRmTm,dateadd(hh,6,@EVALDT)) > 0  and mxRmTm > dateadd(hh,7,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,6,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,6,@EVALDT) and dateadd(hh,7,@EVALDT) then datediff(mi,dateadd(hh,6,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,6,@EVALDT) and dateadd(hh,7,@EVALDT) and mxRmTm between dateadd(hh,6,@EVALDT) and dateadd(hh,7,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,6,@EVALDT) and dateadd(hh,7,@EVALDT) and mxRmTm > dateadd(hh,7,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,7,@EVALDT))
else 0 end as RmOcc_6aT_7aT

,
case
when datediff(mi,mnRmTm,dateadd(hh,7,@EVALDT)) > 0  and mxRmTm > dateadd(hh,8,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,7,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,7,@EVALDT) and dateadd(hh,8,@EVALDT) then datediff(mi,dateadd(hh,7,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,7,@EVALDT) and dateadd(hh,8,@EVALDT) and mxRmTm between dateadd(hh,7,@EVALDT) and dateadd(hh,8,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,7,@EVALDT) and dateadd(hh,8,@EVALDT) and mxRmTm > dateadd(hh,8,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,8,@EVALDT))
else 0 end as RmOcc_7aT_8aT

,
case
when datediff(mi,mnRmTm,dateadd(hh,8,@EVALDT)) > 0  and mxRmTm > dateadd(hh,9,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,8,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,8,@EVALDT) and dateadd(hh,9,@EVALDT) then datediff(mi,dateadd(hh,8,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,8,@EVALDT) and dateadd(hh,9,@EVALDT) and mxRmTm between dateadd(hh,8,@EVALDT) and dateadd(hh,9,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,8,@EVALDT) and dateadd(hh,9,@EVALDT) and mxRmTm > dateadd(hh,9,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,9,@EVALDT))
else 0 end as RmOcc_8aT_9aT

,
case
when datediff(mi,mnRmTm,dateadd(hh,9,@EVALDT)) > 0  and mxRmTm > dateadd(hh,10,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,9,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,9,@EVALDT) and dateadd(hh,10,@EVALDT) then datediff(mi,dateadd(hh,9,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,9,@EVALDT) and dateadd(hh,10,@EVALDT) and mxRmTm between dateadd(hh,9,@EVALDT) and dateadd(hh,10,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,9,@EVALDT) and dateadd(hh,10,@EVALDT) and mxRmTm > dateadd(hh,10,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,10,@EVALDT))
else 0 end as RmOcc_9aT_10aT

,
case
when datediff(mi,mnRmTm,dateadd(hh,10,@EVALDT)) > 0  and mxRmTm > dateadd(hh,11,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,10,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,10,@EVALDT) and dateadd(hh,11,@EVALDT) then datediff(mi,dateadd(hh,10,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,10,@EVALDT) and dateadd(hh,11,@EVALDT) and mxRmTm between dateadd(hh,10,@EVALDT) and dateadd(hh,11,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,10,@EVALDT) and dateadd(hh,11,@EVALDT) and mxRmTm > dateadd(hh,11,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,11,@EVALDT))
else 0 end as RmOcc_10aT_11aT

,
case
when datediff(mi,mnRmTm,dateadd(hh,11,@EVALDT)) > 0  and mxRmTm > dateadd(hh,12,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,11,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,11,@EVALDT) and dateadd(hh,12,@EVALDT) then datediff(mi,dateadd(hh,11,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,11,@EVALDT) and dateadd(hh,12,@EVALDT) and mxRmTm between dateadd(hh,11,@EVALDT) and dateadd(hh,12,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,11,@EVALDT) and dateadd(hh,12,@EVALDT) and mxRmTm > dateadd(hh,12,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,12,@EVALDT))
else 0 end as RmOcc_11aT_12pT

,
case
when datediff(mi,mnRmTm,dateadd(hh,12,@EVALDT)) > 0  and mxRmTm > dateadd(hh,13,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,12,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,12,@EVALDT) and dateadd(hh,13,@EVALDT) then datediff(mi,dateadd(hh,12,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,12,@EVALDT) and dateadd(hh,13,@EVALDT) and mxRmTm between dateadd(hh,12,@EVALDT) and dateadd(hh,13,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,12,@EVALDT) and dateadd(hh,13,@EVALDT) and mxRmTm > dateadd(hh,13,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,13,@EVALDT))
else 0 end as RmOcc_12pT_13pT

,
case
when datediff(mi,mnRmTm,dateadd(hh,13,@EVALDT)) > 0  and mxRmTm > dateadd(hh,14,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,13,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,13,@EVALDT) and dateadd(hh,14,@EVALDT) then datediff(mi,dateadd(hh,13,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,13,@EVALDT) and dateadd(hh,14,@EVALDT) and mxRmTm between dateadd(hh,13,@EVALDT) and dateadd(hh,14,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,13,@EVALDT) and dateadd(hh,14,@EVALDT) and mxRmTm > dateadd(hh,14,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,14,@EVALDT))
else 0 end as RmOcc_13pT_14pT

,
case
when datediff(mi,mnRmTm,dateadd(hh,14,@EVALDT)) > 0  and mxRmTm > dateadd(hh,15,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,14,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,14,@EVALDT) and dateadd(hh,15,@EVALDT) then datediff(mi,dateadd(hh,14,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,14,@EVALDT) and dateadd(hh,15,@EVALDT) and mxRmTm between dateadd(hh,14,@EVALDT) and dateadd(hh,15,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,14,@EVALDT) and dateadd(hh,15,@EVALDT) and mxRmTm > dateadd(hh,15,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,15,@EVALDT))
else 0 end as RmOcc_14pT_15pT

,
case
when datediff(mi,mnRmTm,dateadd(hh,15,@EVALDT)) > 0  and mxRmTm > dateadd(hh,16,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,15,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,15,@EVALDT) and dateadd(hh,16,@EVALDT) then datediff(mi,dateadd(hh,15,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,15,@EVALDT) and dateadd(hh,16,@EVALDT) and mxRmTm between dateadd(hh,15,@EVALDT) and dateadd(hh,16,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,15,@EVALDT) and dateadd(hh,16,@EVALDT) and mxRmTm > dateadd(hh,16,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,16,@EVALDT))
else 0 end as RmOcc_15pT_16pT

,
case
when datediff(mi,mnRmTm,dateadd(hh,16,@EVALDT)) > 0  and mxRmTm > dateadd(hh,17,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,16,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,16,@EVALDT) and dateadd(hh,17,@EVALDT) then datediff(mi,dateadd(hh,16,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,16,@EVALDT) and dateadd(hh,17,@EVALDT) and mxRmTm between dateadd(hh,16,@EVALDT) and dateadd(hh,17,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,16,@EVALDT) and dateadd(hh,17,@EVALDT) and mxRmTm > dateadd(hh,17,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,17,@EVALDT))
else 0 end as RmOcc_16pT_17pT

,
case
when datediff(mi,mnRmTm,dateadd(hh,17,@EVALDT)) > 0  and mxRmTm > dateadd(hh,18,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,17,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,17,@EVALDT) and dateadd(hh,18,@EVALDT) then datediff(mi,dateadd(hh,17,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,17,@EVALDT) and dateadd(hh,18,@EVALDT) and mxRmTm between dateadd(hh,17,@EVALDT) and dateadd(hh,18,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,17,@EVALDT) and dateadd(hh,18,@EVALDT) and mxRmTm > dateadd(hh,18,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,18,@EVALDT))
else 0 end as RmOcc_17pT_18pT

,
case
when datediff(mi,mnRmTm,dateadd(hh,18,@EVALDT)) > 0  and mxRmTm > dateadd(hh,19,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,18,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,18,@EVALDT) and dateadd(hh,19,@EVALDT) then datediff(mi,dateadd(hh,18,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,18,@EVALDT) and dateadd(hh,19,@EVALDT) and mxRmTm between dateadd(hh,18,@EVALDT) and dateadd(hh,19,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,18,@EVALDT) and dateadd(hh,19,@EVALDT) and mxRmTm > dateadd(hh,19,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,19,@EVALDT))
else 0 end as RmOcc_18pT_19pT

,
case
when datediff(mi,mnRmTm,dateadd(hh,19,@EVALDT)) > 0  and mxRmTm > dateadd(hh,20,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,19,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,19,@EVALDT) and dateadd(hh,20,@EVALDT) then datediff(mi,dateadd(hh,19,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,19,@EVALDT) and dateadd(hh,20,@EVALDT) and mxRmTm between dateadd(hh,19,@EVALDT) and dateadd(hh,20,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,19,@EVALDT) and dateadd(hh,20,@EVALDT) and mxRmTm > dateadd(hh,20,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,20,@EVALDT))
else 0 end as RmOcc_19pT_20pT

,
case
when datediff(mi,mnRmTm,dateadd(hh,20,@EVALDT)) > 0  and mxRmTm > dateadd(hh,21,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,20,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,20,@EVALDT) and dateadd(hh,21,@EVALDT) then datediff(mi,dateadd(hh,20,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,20,@EVALDT) and dateadd(hh,21,@EVALDT) and mxRmTm between dateadd(hh,20,@EVALDT) and dateadd(hh,21,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,20,@EVALDT) and dateadd(hh,21,@EVALDT) and mxRmTm > dateadd(hh,21,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,21,@EVALDT))
else 0 end as RmOcc_20pT_21pT

,
case
when datediff(mi,mnRmTm,dateadd(hh,21,@EVALDT)) > 0  and mxRmTm > dateadd(hh,22,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,21,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,21,@EVALDT) and dateadd(hh,22,@EVALDT) then datediff(mi,dateadd(hh,21,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,21,@EVALDT) and dateadd(hh,22,@EVALDT) and mxRmTm between dateadd(hh,21,@EVALDT) and dateadd(hh,22,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,21,@EVALDT) and dateadd(hh,22,@EVALDT) and mxRmTm > dateadd(hh,22,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,22,@EVALDT))
else 0 end as RmOcc_21pT_22pT

,
case
when datediff(mi,mnRmTm,dateadd(hh,22,@EVALDT)) > 0  and mxRmTm > dateadd(hh,23,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,22,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,22,@EVALDT) and dateadd(hh,23,@EVALDT) then datediff(mi,dateadd(hh,22,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,22,@EVALDT) and dateadd(hh,23,@EVALDT) and mxRmTm between dateadd(hh,22,@EVALDT) and dateadd(hh,23,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,22,@EVALDT) and dateadd(hh,23,@EVALDT) and mxRmTm > dateadd(hh,23,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,23,@EVALDT))
else 0 end as RmOcc_22pT_23pT,

 case when datediff(mi,mnRmTm,dateadd(hh,23,@EVALDT)) > 0  and mxRmTm > dateadd(hh,24,@EVALDT) then 60
when datediff(mi,mnRmTm,dateadd(hh,23,@EVALDT)) > 0 and mxRmTm  between dateadd(hh,23,@EVALDT) and dateadd(hh,24,@EVALDT) then datediff(mi,dateadd(hh,23,@EVALDT),mxRmTm)
when mnRmTm between dateadd(hh,23,@EVALDT) and dateadd(hh,24,@EVALDT) and mxRmTm between dateadd(hh,23,@EVALDT) and dateadd(hh,24,@EVALDT) then datediff(mi,mnRmTm,mxRmTm)
when mnRmTm between dateadd(hh,23,@EVALDT) and dateadd(hh,24,@EVALDT) and mxRmTm > dateadd(hh,24,@EVALDT) then datediff(mi,mnRmTm,dateadd(hh,24,@EVALDT))
else 0 end as RmOcc_23pT_24pT,

mnRmTm,mxRmTm,datepart(dw,@EVALDT) as DOW,
case when datepart(dw,mnRmTm) = 1 then 'Sun' when datepart(dw,mnRmTm) = 2 then 'Mon' when datepart(dw,mnRmTm) = 3 then 'Tues'
when datepart(dw,mnRmTm) = 4 then 'Weds' when datepart(dw,mnRmTm) = 5 then 'Thurs' when datepart(dw,mnRmTm) = 6 then 'Fri' when datepart(dw,mnRmTm) = 7 then 'Sat' end StartingDOW
,case when datepart(dw,mxRmTm) = 1 then 'Sun' when datepart(dw,mxRmTm) = 2 then 'Mon' when datepart(dw,mxRmTm) = 3 then 'Tues'
when datepart(dw,mxRmTm) = 4 then 'Weds' when datepart(dw,mxRmTm) = 5 then 'Thurs' when datepart(dw,mxRmTm) = 6 then 'Fri' when datepart(dw,mxRmTm) = 7 then 'Sat' end EndingDOW
--, * --use to see all times and data
 into #tempF
from (
Select c3.*, (select top 1 cc.ROOM_NAME from  clarity..clarity_rom cc where cc.ROOM_ID = c3.ROOM_ID) Room,
 datepart(d,mnRmTm) rmMnd,datepart(hh,mnRmTm) rmMnHr,
  datepart(d,mxRmTm) rmMxd,datepart(hh,mxRmTm) rmMxHr,
 fed.ACUITY_LEVEL_C esi,
fed.ADT_ARRIVAL_DTTM, fed.ED_DEPARTURE_DTTM, fed.ED_DISPOSITION_DTTM,fed.ED_DISPOSITION_C,
       datediff(minute, fed.ADT_ARRIVAL_DTTM,c3.mnRmTm) Arr2Rm,
	   datediff(mi, fed.ED_DISPOSITION_DTTM, fed.ED_DEPARTURE_DTTM) Disp2Dep

 from (select c2.PAT_ENC_CSN_ID ,room_id, min(Real_bed_time) mnRmTm, max(Real_bed_time) mxRmTm,
  datediff(mi, min(Real_bed_time),max(Real_bed_time)) DfRmTm

 from cte_2 c2  Group by c2.PAT_ENC_CSN_ID,room_id) c3
 join clarity..F_ED_ENCOUNTERS fed on c3.PAT_ENC_CSN_ID = fed.PAT_ENC_CSN_ID and
  datediff(d,fed.ADT_ARRIVAL_DTTM,@STDT) between '-1' and '2'
   --and  fed.ED_DEPARTURE_DTTM  between @EVALDT and @ENDDT
  ) ghg
 where  CAST(mxRmTm as DATE) > dateadd(d,0,@STDT) AND Room like @CareArea + '%'
 ;
--- select * from #tempF

with cte_wr as (select fed.pat_id, fed.pat_enc_csn_id,
coalesce(dee.ROOMED_DTTM,fed.ed_departure_dttm) rmd, fed.adt_arrival_dttm arr,fed.ed_departure_dttm dep


 from clarity..f_ed_encounters  fed
join clarity..dm_ED_ENC dee on fed.pat_enc_Csn_id = dee.pat_enc_Csn_id
where
 fed.first_emergency_department_id = '3070021' and (fed.adt_arrival_dttm < dateadd(hh,24,@EVALDT) and fed.ed_disposition_dttm > dateadd(hh,0,@EVALDT)))


Select
1 as RKRM,1 as 	DayRoomTm,	pat_enc_csn_id,'-WR' as Room, 1	rmMnd,1	rmMnHr,1 rmMxd,1 rmMxHr, 1 esi,'disp' as 	ed_disposition_c,
	arr mnRmTm,rmd	mxRmTm,	datepart(dw,@EVALDT) as DOW,
case when datepart(dw,rmd) = 1 then 'Sun' when datepart(dw,rmd) = 2 then 'Mon' when datepart(dw,rmd) = 3 then 'Tues'
when datepart(dw,rmd) = 4 then 'Weds' when datepart(dw,rmd) = 5 then 'Thurs' when datepart(dw,rmd) = 6 then 'Fri' when datepart(dw,rmd) = 7 then 'Sat' end StartingDOW
,case when datepart(dw,rmd) = 1 then 'Sun' when datepart(dw,rmd) = 2 then 'Mon' when datepart(dw,rmd) = 3 then 'Tues'
when datepart(dw,rmd) = 4 then 'Weds' when datepart(dw,rmd) = 5 then 'Thurs' when datepart(dw,rmd) = 6 then 'Fri'
when datepart(dw,rmd) = 7 then 'Sat' end EndingDOW,
InWr0a1a as RmOcc_MN_1aT, InWr1a2a as RmOcc_1aT_2aT, InWr2a3a as RmOcc_2aT_3aT,	InWr3a4a as RmOcc_3aT_4aT,
InWr4a5a as RmOcc_4aT_5T,InWr5a6a as RmOcc_5aT_6T,InWr6a7a as RmOcc_6aT_7aT, InWr7a8a as RmOcc_7aT_8aT,
InWr8a9a as RmOcc_8aT_9aT, InWr9a10a as RmOcc_9aT_10aT, InWr10a11a as RmOcc_10aT_11aT,	InWr11to12 as RmOcc_11aT_12pT,
InWr12p13p as RmOcc_12pT_13pT,InWr13p14p as RmOcc_13pT_14pT,InWr14p15p as RmOcc_14pT_15pT,InWr15p16p as RmOcc_15pT_16pT,
InWr16p17p as RmOcc_16pT_17pT,InWr17p18p as RmOcc_17pT_18pT,InWr18p19p as RmOcc_18pT_19pT,InWr19p20p as RmOcc_19pT_20pT,
InWr20p21p as RmOcc_20pT_21pT,InWr21p22p as RmOcc_21pT_22pT,InWr22p23p as RmOcc_22pT_23pT,InWr23p24p as RmOcc_23pT_24pT

into #WR
from (

select
case when arr < dateadd(hh,1,@EVALDT) and rmd > dateadd(hh,0,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1 else 0 end InWr0a1a,
case when arr < dateadd(hh,2,@EVALDT) and rmd > dateadd(hh,1,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1  else 0 end
 InWr1a2a,
case when arr < dateadd(hh,3,@EVALDT) and rmd > dateadd(hh,2,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1 else 0 end
 InWr2a3a,

case when arr < dateadd(hh,4,@EVALDT) and rmd > dateadd(hh,3,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1 else 0 end InWr3a4a,


case when arr < dateadd(hh,5,@EVALDT) and rmd > dateadd(hh,4,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1 else 0 end  InWr4a5a,

case when arr < dateadd(hh,6,@EVALDT) and rmd > dateadd(hh,5,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1 else 0 end
InWr5a6a,
case when arr < dateadd(hh,7,@EVALDT) and rmd > dateadd(hh,6,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1 else 0 end InWr6a7a,
case when arr < dateadd(hh,8,@EVALDT) and rmd > dateadd(hh,7,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1 else 0 end InWr7a8a,
case when arr < dateadd(hh,9,@EVALDT) and rmd > dateadd(hh,8,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1 else 0 end InWr8a9a,
case when arr < dateadd(hh,10,@EVALDT) and rmd > dateadd(hh,9,@EVALDT) and datediff(mi,arr,rmd) > '18'
 then 1 else 0 end InWr9a10a,
case when arr < dateadd(hh,11,@EVALDT) and rmd > dateadd(hh,10,@EVALDT) and datediff(mi,arr,rmd) > '18'
 then 1 else 0 end InWr10a11a,
case when arr < dateadd(hh,12,@EVALDT) and rmd > dateadd(hh,11,@EVALDT) and datediff(mi,arr,rmd) > '18'
 then 1 else 0 end  InWr11to12,


case when arr < dateadd(hh,13,@EVALDT) and rmd > dateadd(hh,12,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1 else 0 end InWr12p13p,

case when arr < dateadd(hh,14,@EVALDT) and rmd > dateadd(hh,13,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1 else 0 end InWr13p14p,
case when arr < dateadd(hh,15,@EVALDT) and rmd > dateadd(hh,14,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1 else 0 end InWr14p15p,
case when arr < dateadd(hh,16,@EVALDT) and rmd > dateadd(hh,15,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1 else 0 end InWr15p16p,
case when arr < dateadd(hh,17,@EVALDT) and rmd > dateadd(hh,16,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1 else 0 end InWr16p17p,
case when arr < dateadd(hh,18,@EVALDT) and rmd > dateadd(hh,17,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1 else 0 end InWr17p18p,
case when arr < dateadd(hh,19,@EVALDT) and rmd > dateadd(hh,18,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1 else 0 end InWr18p19p,
case when arr < dateadd(hh,20,@EVALDT) and rmd > dateadd(hh,19,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1 else 0 end InWr19p20p,
case when arr < dateadd(hh,21,@EVALDT) and rmd > dateadd(hh,20,@EVALDT) and datediff(mi,arr,rmd) > '18'
 then 1 else 0 end InWr20p21p,
case when arr < dateadd(hh,22,@EVALDT) and rmd > dateadd(hh,21,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1 else 0 end InWr21p22p,
case when arr < dateadd(hh,23,@EVALDT) and rmd > dateadd(hh,22,@EVALDT) and datediff(mi,arr,rmd) > '18'
then 1 else 0 end InWr22p23p,
case when arr < dateadd(hh,24,@EVALDT) and rmd > dateadd(hh,23,@EVALDT) and datediff(mi,arr,rmd) > '18'
 then 1 else 0 end InWr23p24p,

*
 from cte_wr

 ) wrr ;


select
case when Rmm IN('Y33A','Y33B','Y33C','Y33D','Y33E','Y33F','Y33G') then 'Y33s' else Rmm end as Room
,* from (
select
RKRM,	DayRoomTm,	pat_enc_csn_id,	Room as Rmm,	rmMnd	,rmMnHr,	rmMxd,	rmMxHr,	esi,	ed_disposition_c,	mnRmTm	,mxRmTm,	DOW,	StartingDOW,	EndingDOW,	RmOcc_MN_1aT,	RmOcc_1aT_2aT,	RmOcc_2aT_3aT	,RmOcc_3aT_4aT,	RmOcc_4aT_5T	,RmOcc_5aT_6T	,RmOcc_6aT_7aT	,RmOcc_7aT_8aT	,RmOcc_8aT_9aT,	RmOcc_9aT_10aT,	RmOcc_10aT_11aT,	RmOcc_11aT_12pT	,RmOcc_12pT_13pT,	RmOcc_13pT_14pT	,RmOcc_14pT_15pT,	RmOcc_15pT_16pT,	RmOcc_16pT_17pT,	RmOcc_17pT_18pT,	RmOcc_18pT_19pT,	RmOcc_19pT_20pT,	RmOcc_20pT_21pT,	RmOcc_21pT_22pT	,RmOcc_22pT_23pT	,RmOcc_23pT_24pT
 from #tempF tf2
union
select * from #WR) CC

----- File: KS_PI_RES_Metricsdec24a.rdl -----
select * from tbl_aKS_Step2_Union_Dec6_24
 where  yyr IN(@Year) and mmonth in(@Month)  and Keyres IN(@Resident) and ESI in(@ESI) and dispo IN(@Disp) and Trauma in(@Trauma)
and FirstED in(@ED)
select dispp from (
select 'DC' as dispp UNION
select  'Adm' as dispp UNION
select  'CRC' as dispp UNION select
'Oth' as dispp ) ff
SELECT ESI from (
Select '1' as ESI UNION
Select '2' as ESI UNION
Select '3' as ESI UNION
Select '4' as ESI UNION
Select '5' as ESI
) ESS
select RES,SRVC,pg  from (


Select 'Corrigan, Kaitlyn' as RES,'EM' as SRVC,'c1' as pg union
 Select 'Holston, Jamila' as RES,'EM' as SRVC,'c1' as pg union
 Select 'Abezis, Aliza' as RES,'EM' as SRVC,'c1' as pg union
 Select 'Tretner, Erika' as RES,'EM' as SRVC,'c1' as pg union
 Select 'Bdeir, Almokhtar' as RES,'EM' as SRVC,'c1' as pg union
 Select 'Gosman, Andreea' as RES,'EM' as SRVC,'c1' as pg union
 Select 'McFerran, Jared' as RES,'EM' as SRVC,'c1' as pg union
 Select 'Arevalo, Ian' as RES,'EM' as SRVC,'c1' as pg union
 Select 'Harrigan, Quinn' as RES,'EM' as SRVC,'c1' as pg union
 Select 'Cermak, Rachel' as RES,'EM' as SRVC,'c1' as pg union
 Select 'Naumann, Jesse' as RES,'EM' as SRVC,'c1' as pg union
 Select 'Peller, Laura' as RES,'EM' as SRVC,'c1' as pg union
 Select 'Gaines, Aliyah' as RES,'EM' as SRVC,'c1' as pg union
 Select 'Murphy, Sophia' as RES,'EM' as SRVC,'c1' as pg



union
Select 'Marques, Andre' as RES,'EM' as SRVC,'c2' as pg union
 Select 'Tan, Kevin' as RES,'EM' as SRVC,'c2' as pg union
 Select 'Hintze, Zackary' as RES,'EM' as SRVC,'c2' as pg union
 Select 'Nygren, Kiley' as RES,'EM' as SRVC,'c2' as pg union
 Select 'Profozich, Alexa' as RES,'EM' as SRVC,'c2' as pg union
 Select 'Raju, Richu' as RES,'EM' as SRVC,'c2' as pg union
 Select 'Kokoska, Samantha' as RES,'EM' as SRVC,'c2' as pg union
 Select 'Kathard, Rahul' as RES,'EM' as SRVC,'c2' as pg union
 Select 'Borne, Elias' as RES,'EM' as SRVC,'c2' as pg union
 Select 'Ben-Ami, Ilan' as RES,'EM' as SRVC,'c2' as pg union
 Select 'Crowe, Molly' as RES,'EM' as SRVC,'c2' as pg union
 Select 'Carr, Amanda' as RES,'EM' as SRVC,'c2' as pg union
 Select 'Laxner, Jeremy' as RES,'EM' as SRVC,'c2' as pg union
 Select 'Tasillo, Abriana' as RES,'EM' as SRVC,'c2' as pg union


Select 'Sprunt, Laura' as RES,'EM' as SRVC,'c3' as pg union
 Select 'Cohen, Katey' as RES,'EM' as SRVC,'c3' as pg union
 Select 'Habiyaremye, Terrence' as RES,'EM' as SRVC,'c3' as pg union
 Select 'Herrera, Rachael' as RES,'EM' as SRVC,'c3' as pg union
 Select 'Newlin, Chloe' as RES,'EM' as SRVC,'c3' as pg union
 Select 'Barnes, Megan' as RES,'EM' as SRVC,'c3' as pg union
 Select 'Glodjo, Talia' as RES,'EM' as SRVC,'c3' as pg union
 Select 'DeBrady, Chinelo' as RES,'EM' as SRVC,'c3' as pg union
 Select 'Ahuja, Sonali' as RES,'EM' as SRVC,'c3' as pg union
 Select 'Bishop, Nicholas' as RES,'EM' as SRVC,'c3' as pg union
 Select 'Pilato, Tara' as RES,'EM' as SRVC,'c3' as pg union
 Select 'Walker, Lorena' as RES,'EM' as SRVC,'c3' as pg union
 Select 'Hamilton, Callum' as RES,'EM' as SRVC,'c3' as pg union
 Select 'ROSENFELD-BARNHARD, GAVRIEL' as RES,'EM' as SRVC,'c3' as pg

) tblres
where SRVC in('EM') and pg IN(@PGY) -- ('c3','cg','cg')

----- File: VulgamSSRS_Bup_MethadoneAll.rdl -----


WITH
CTE_1 AS (
    SELECT
        PAT_ID AS ENCID2,
        PAT_ENC_CSN_ID AS CSNID2,
        Contact_Date,
        PE.DEPARTMENT_ID AS PE_DEPID,
        ADT_ARRIVAL_TIME,
        DISPO
    FROM dbo.PAT_ENC PE
    LEFT OUTER JOIN (
        SELECT
            PAT_ID AS ENCID,
            PAT_ENC_CSN_ID AS CSNID,
            ADT_ARRIVAL_TIME,
            DEPARTMENT_ID AS EDDEPT,
            ED_DISPOSITION_C AS DISPO
        FROM dbo.PAT_ENC_HSP
        WHERE
            ED_DISPOSITION_C = 1
            AND ADT_ARRIVAL_TIME BETWEEN @STDT AND @ENDDT
            AND (
                (DEPARTMENT_ID IN ('3050038', '3050047') AND @DepartmentFilter = 'EC_TC_EDs')
                OR (DEPARTMENT_ID LIKE '%' AND @DepartmentFilter = 'All')
                OR (DEPARTMENT_ID NOT IN ('3050038', '3050047') AND @DepartmentFilter = 'All_Exc_EDs')
            )
    ) PEH ON PE.PAT_ENC_CSN_ID = PEH.CSNID
    WHERE
        ENC_TYPE_C IN (3, 101)
        AND CONTACT_DATE BETWEEN @STDT AND @ENDDT
),

-- Continue with the rest of your query
CTE_MedsRx AS (
    SELECT
        PAT_ENC_CSN_ID AS CSNIDB,
        ORDERING_DATE,
        DESCRIPTION AS med,
        ORDER_CLASS_C,
        AUTHRZING_PROV_ID AS AuPROVID
    FROM dbo.ORDER_MED
    WHERE
        ORDER_CLASS_C IN ('1', '12')
        AND ORDERING_DATE BETWEEN @STDT AND @ENDDT
        AND (DESCRIPTION LIKE '%BUPRENORPH%' OR DESCRIPTION LIKE '%methadone%')
),

CTE_PATMRN AS (
    SELECT
        PAT_ID AS PID,
        PAT_MRN_ID AS MRN
    FROM dbo.PATIENT
),

CTE_FU AS (
    SELECT
        PAT_ENC_CSN_ID AS FUCSN,
        ED_FUP_DEPT_ID AS FUID
    FROM dbo.ED_FOLLOWUP_INFO
),

CTE_DEP AS (
    SELECT
        DEPARTMENT_NAME,
        DEPARTMENT_ID AS DEPT_ID
    FROM dbo.CLARITY_DEP
)

-- Main query
SELECT
    CSNIDB,
    Buprenorphine,
    med,
    RXer,
    CASE
        WHEN fed.first_emergency_department_id LIKE '3050038' THEN 'EC'
        WHEN fed.first_emergency_department_id LIKE '3050047' THEN 'TC'
        WHEN fed.first_emergency_department_id LIKE '3050218' THEN 'JC'
        WHEN fed.first_emergency_department_id LIKE '3050048' THEN 'CRC'
        ELSE 'Oth'
    END AS ED_Site,
    (SELECT TOP 1 DATEDIFF(mi, ADT_ARRIVAL_TIME, ED_DEPARTURE_TIME)
     FROM dbo.PAT_ENC_HSP ph
     WHERE ph.pat_enc_Csn_id = CSNIDB) AS EDLOS,
    (SELECT BILL_NUM
     FROM dbo.PAT_ENC_2
     WHERE PAT_ENC_CSN_ID = CSNIDB) AS ACCTNUM,
    COALESCE(P_Site, 'NA') AS Site,
    PE_DEPID,
    CONTACT_DATE,
    ORDERING_DATE,
    ORDER_CLASS_C,
    MRN,
    FUID,
    (SELECT TOP 1 DEPARTMENT_NAME
     FROM CTE_DEP AS CTE_DEP_1
     WHERE DEPT_ID = FUID) AS DName
FROM (
    SELECT
        *,
        CASE
            WHEN ORDER_CLASS_C = 1 THEN 'Given at Facility'
            WHEN ORDER_CLASS_C = 12 THEN 'Prescribed'
            ELSE 'oth'
        END AS Buprenorphine,
        (SELECT TOP 1 DEPARTMENT_NAME
         FROM Clarity..CLarity_DEP CD
         WHERE CD.DEPARTMENT_ID = PE_DEPID) AS P_Site,
        (SELECT prov_name
         FROM clarity_SER SER
         WHERE ser.PRov_ID = auprovid) AS RXer
    FROM (
        SELECT
            MRX.med,
            MRX.CSNIDB,
            MRX.ORDERING_DATE,
            MRX.ORDER_CLASS_C,
            CONTACT_DATE,
            EDFEB.PE_DEPID,
            MRX.AuPROVID,
            (SELECT MRN
             FROM CTE_PATMRN AS CTE_PATMRN_1
             WHERE PID = EDFEB.ENCID2) AS MRN,
            CFU.FUID
        FROM CTE_MedsRx AS MRX
        INNER JOIN CTE_1 AS EDFEB ON MRX.CSNIDB = EDFEB.CSNID2
        LEFT OUTER JOIN CTE_FU AS CFU ON CFU.FUCSN = EDFEB.CSNID2
    ) AS DDD
) AS DFD
LEFT OUTER JOIN f_ed_encounters fed ON CSNIDB = fed.pat_enc_Csn_id
GROUP BY
    CSNIDB,
    Buprenorphine,
    med,
    P_Site,
    fed.first_emergency_department_id,
    PE_DEPID,
    CONTACT_DATE,
    ORDERING_DATE,
    ORDER_CLASS_C,
    MRN,
    FUID,
    RXer;

----- File: APP_Result_Notes.rdl -----
  SELECT
    FORMAT(create_instant_dttm, 'yyyy-MM') AS NoteMonth, -- Extracts the Year-Month format
    FORMAT(create_instant_dttm, 'yyyy-MM-dd') AS NoteDay, -- Extracts the Year-Month-Day format
   Prov_name AS ProviderName, -- Provider name
   prov_type AS ProviderType, -- Provider type (e.g., Doctor, Nurse Practitioner)
    COUNT(note_id) AS NoteCount, -- Count the number of notes created,
	EDsite Site

	from (

  select fed.pat_id, fed.pat_enc_csn_id,hin.note_id,cls.prov_type,Prov_name,
 case when  fed.first_emergency_department_id = '3050047' then 'TC'
when  fed.first_emergency_department_id = '3050038' then 'EC'
when  fed.first_emergency_department_id = '3050218' then 'JC'else 'Oth' end as EDSite,
    hin.current_author_id,hin.create_instant_dttm,fed.ED_Departure_dttm,fed.first_emergency_department_id

 --(select top 1 note_id   from hno_info  where hin.pat_enc_csn_id = fed.pat_enc_Csn_id and ip_note_type_c = '77') ResultNote

   from f_ed_encounters fed
  join   hno_info hin on hin.pat_enc_csn_id = fed.pat_enc_Csn_id and hin.ip_note_type_c = '77'
  join clarity_ser cls on cls.prov_id = hin.current_author_id
  where fed.adt_arrival_date -- between dateadd(d,-10,getdate()) and  dateadd(d,-4,getdate())
BETWEEN @StartDate AND @StopDate
  and fed.first_emergency_department_id in ('3050047','3050038','3050218','3070021') and prov_type in ('Physician Assistant','Nurse Practitioner')
) hh group by     FORMAT(create_instant_dttm, 'yyyy-MM'),
    FORMAT(create_instant_dttm, 'yyyy-MM-dd'),
    Prov_name,EDsite,
    prov_type


----- File: AttendMetric30dExamineAdmHO2.rdl -----
DECLARE @STDTA AS DATETIME = DATEADD(MONTH, DATEDIFF(MONTH, 0, GETDATE()) - 1, 0); -- First day of previous month
DECLARE @STDT AS FLOAT = CAST(DATEDIFF(d, '12/31/1840', @STDTA) AS FLOAT);
DECLARE @ENDDTA AS DATETIME = DATEADD(MONTH, DATEDIFF(MONTH, 0, GETDATE()), -1); -- Last Day of previous month
DECLARE @ENDDT AS FLOAT = CAST(DATEDIFF(d, '12/31/1840', @ENDDTA) AS FLOAT);
if object_id('tempdb..#mainall') is not null
   drop table #mainall;


WITH CTE_MAIN AS (Select * from (SELECT PEH.PAT_ENC_CSN_ID AS CSNM,
                         FEE.FIRST_EMERGENCY_DEPARTMENT_ID AS EDsite,
                         FEE.FIRST_ED_ATTEND_PROV_ID AS PROVID,
                         FEE.LAST_ED_ATTEND_PROV_ID AS LPROVID,
                                         (SELECT  top 1 DEE.KEY_MIDLEVEL_ID  FROM
dbo.DM_ED_ENC DEE where DEE.PAT_ENC_CSN_ID = PEH.PAT_ENC_CSN_ID) AS MIDID,
                         PEH.ED_DISPOSITION_C AS DISPC,
                         PEH.ADT_ARRIVAL_TIME AS ARRTM,PEH.ED_DISP_TIME DISPPTM,
                        PEH.ED_DEPARTURE_TIME AS DEPTM
                    FROM CLARITY..PAT_ENC_HSP PEH
                            INNER JOIN CLARITY..F_ED_ENCOUNTERS FEE ON FEE.PAT_ENC_CSN_ID = PEH.PAT_ENC_CSN_ID
                      AND FEE.FIRST_EMERGENCY_DEPARTMENT_ID IN ('3050038', '3050047','3050218')
                   WHERE round(PEH.PAT_ENC_DATE_REAL,0) BETWEEN @STDT and @ENDDT
				   --AND  FEE.FIRST_ED_ATTEND_PROV_ID IN ('1447','1214') --,'1010146')
                    AND PEH.ED_DISPOSITION_C IN ('1', '2', '3', '4', '10', '8', '11', '14', '20')
		) noMid where MIDID is null

)
select * into #mainall from cte_main
;
With   CTE_SIGN AS (  SELECT PEH.PAT_ENC_CSN_ID AS CSNS ,
                           MIN(NET.IP_ACTION_DTTM) AS SignTm
                      FROM CLARITY..PAT_ENC_HSP PEH join #mainall ma on ma.csnM = peh.pat_enc_csn_id
                              JOIN CLARITY..HNO_INFO HI WITH (INDEX(EIX_HNO_INFO__CSN_ID)) ON HI.PAT_ENC_CSN_ID = PEH.PAT_ENC_CSN_ID
                                                       AND HI.IP_NOTE_TYPE_C = '19'
                                 JOIN CLARITY..NOTE_EDIT_TRAIL NET ON NET.NOTE_ID = HI.NOTE_ID
                                                                  AND NET.IP_ACTION_ON_NOTE_C = 2
                     WHERE round(PEH.PAT_ENC_DATE_REAL,0) BETWEEN @STDT and @ENDDT
                  GROUP BY PEH.PAT_ENC_CSN_ID)
,
     CTE_VERB AS (select * from (SELECT EIPI.PAT_ENC_CSN_ID AS CSNV,
                         EIEI.EVENT_RECORD_TIME AS VerbTm,
                         ROW_NUMBER() OVER (PARTITION BY EIPI.PAT_ENC_CSN_ID ORDER BY EIEI.EVENT_RECORD_TIME) RK
                    FROM CLARITY..PAT_ENC_HSP PEH join #mainall ma on ma.csnM = peh.pat_enc_csn_id
                            JOIN CLARITY..ED_IEV_PAT_INFO EIPI ON EIPI.PAT_ENC_CSN_ID = PEH.PAT_ENC_CSN_ID
                                                              AND EIPI.TYPE_ID = '45'
                               JOIN CLARITY..ED_IEV_EVENT_INFO EIEI ON EIEI.EVENT_ID = EIPI.EVENT_ID
                                                                   AND EIEI.EVENT_TYPE = '257'
                                                                   AND EIEI.EVENT_DISPLAY_NAME = 'Hospitalist Responded'
                                                                   AND EIEI.EVENT_DEPT_ID IN ('3050047', '3050038','3050218')
                   WHERE round(PEH.PAT_ENC_DATE_REAL,0) BETWEEN @STDT and @ENDDT) cvw where rk = 1


),
 CTE_VERBFLO AS (select * from (SELECT PEH.PAT_ENC_CSN_ID,--T3
                        CASE WHEN LEN(IFM.MEAS_VALUE) > 3 THEN 1 ELSE 0 END AS VHO,
                        ROW_NUMBER() OVER (PARTITION BY PEH.PAT_ENC_CSN_ID ORDER BY IFM.RECORDED_TIME) RK
                   FROM CLARITY..PAT_ENC_HSP PEH join #mainall ma on ma.csnM = peh.pat_enc_csn_id
                           JOIN CLARITY..IP_FLWSHT_REC IFR ON IFR.INPATIENT_DATA_ID = PEH.INPATIENT_DATA_ID
                              JOIN CLARITY..IP_FLWSHT_MEAS AS IFM ON IFM.FSD_ID = IFR.FSD_ID
                                                                 AND IFM.FLT_ID = '329'
                                                                 AND IFM.FLO_MEAS_ID = '44570'
                  WHERE round(PEH.PAT_ENC_DATE_REAL,0) BETWEEN @STDT and @ENDDT) vfo where rk = 1
),
     CTE_TRA AS (Select * from (SELECT PEH.PAT_ENC_CSN_ID AS CSNTR,
                        1 TRNAME,
                        ROW_NUMBER() OVER (PARTITION BY PEH.PAT_ENC_CSN_ID ORDER BY EIPI.EVENT_ID) RK
                   FROM CLARITY..PAT_ENC_HSP PEH join #mainall ma on ma.csnM = peh.pat_enc_csn_id
                           INNER JOIN CLARITY..ED_IEV_PAT_INFO EIPI ON EIPI.PAT_ENC_CSN_ID = PEH.PAT_ENC_CSN_ID
                              INNER JOIN CLARITY..ED_IEV_EVENT_INFO EIEI ON EIEI.EVENT_ID = EIPI.EVENT_ID
                                                                        AND EIEI.EVENT_TYPE = '1603438201'
                                                                        AND EIEI.EVENT_DEPT_ID = 3050047
                                                                        AND EIEI.EVENT_DISPLAY_NAME LIKE '%TRA%'
    WHERE round(PEH.PAT_ENC_DATE_REAL,0) BETWEEN @STDT and @ENDDT) tra where rk =1
),


CTE_PROC AS (  SELECT PEH.PAT_ENC_CSN_ID,
                           COUNT(ORDER_PROC_ID) AS ORDPID
                      FROM CLARITY..PAT_ENC_HSP PEH join #mainall ma on ma.csnM = peh.pat_enc_csn_id
                              JOIN CLARITY..ORDER_PROC OP ON OP.PAT_ENC_CSN_ID = PEH.PAT_ENC_CSN_ID
                                                         AND ORDER_TYPE_C = 5
                                                         AND ORDER_STATUS_C = 5  AND OP.DESCRIPTION like 'XR%'
                                                         AND INSTANTIATED_TIME IS NOT NULL
                                                         AND RADIOLOGY_STATUS_C IS NOT NULL
                     WHERE  PEH.ED_DISPOSITION_C IN ('1') and round(PEH.PAT_ENC_DATE_REAL,0) BETWEEN @STDT and @ENDDT
                  GROUP BY PEH.PAT_ENC_CSN_ID),


     CTE_ORST AS (  SELECT PEH.PAT_ENC_CSN_ID,
                           COUNT(OS.ORDER_ID) ORDSTID
                      FROM CLARITY..PAT_ENC_HSP PEH join #mainall ma on ma.csnM = peh.pat_enc_csn_id
                              JOIN CLARITY..ORDER_PROC OP ON OP.PAT_ENC_CSN_ID = PEH.PAT_ENC_CSN_ID
                                                         AND ORDER_TYPE_C = 5
                                                         AND ORDER_STATUS_C = 5   AND OP.DESCRIPTION like 'XR%'
                                                         AND INSTANTIATED_TIME IS NOT NULL
                                                         AND RADIOLOGY_STATUS_C IS NOT NULL
                                 JOIN CLARITY..ORDER_STATUS OS ON OS.ORDER_ID = OP.ORDER_PROC_ID
                                                              AND OS.WET_READS_C = 1
                     WHERE round(PEH.PAT_ENC_DATE_REAL,0) BETWEEN @STDT and @ENDDT  AND PEH.ED_DISPOSITION_C IN ('1')
                  GROUP BY PEH.PAT_ENC_CSN_ID),
     CTE_IFM AS (SELECT PEH.PAT_ENC_CSN_ID,--T3
                        CASE WHEN LEN(IFM.MEAS_VALUE) > 3 THEN 1 ELSE 0 END AS T3F,
                        ROW_NUMBER() OVER (PARTITION BY PEH.PAT_ENC_CSN_ID ORDER BY IFM.RECORDED_TIME) RK
                   FROM CLARITY..PAT_ENC_HSP PEH join #mainall ma on ma.csnM = peh.pat_enc_csn_id
                           JOIN CLARITY..IP_FLWSHT_REC IFR ON IFR.INPATIENT_DATA_ID = PEH.INPATIENT_DATA_ID
                              JOIN CLARITY..IP_FLWSHT_MEAS AS IFM ON IFM.FSD_ID = IFR.FSD_ID
                                                                 AND IFM.FLT_ID = '354'
                                                                 AND IFM.FLO_MEAS_ID = '16047809'
                  WHERE round(PEH.PAT_ENC_DATE_REAL,0) BETWEEN @STDT and @ENDDT)

Select * ,
Case when (Case when AdmitsTot >0 then 1.0*CHB/AdmitsTot end) > .99 then 1.0 else
(Case when AdmitsTot >0 then 1.0*CHB/AdmitsTot end) end as  AdmSignVOPTLperc,

Case when AdmitsTot > 0 then 1.0*CHSS/AdmitsTot end as AdmSignedperc


, CASE when DIapp4W > 0 then  1.0*TOTWTRD/DIapp4W end as Wetpec
,(Select top 1 PROV_NAME FROM CLARITY..CLARITY_SER CSR  WHERE  CSR.PROV_ID = PROVID) as ATTNAME,
(Select top 1 PROV_NAME FROM CLARITY..CLARITY_SER CSR  WHERE  CSR.PROV_ID = MIDID) as PANAME

From (
Select PROVID,MIDID, COUNT(Distinct CSNM) as PatCnt,
SUM(DConly) as Discharges,SUM(COALESCE(T3F,0)) as T3s,
 SUM(case when ADMs = 1 AND  SignGood = 1 then 1  else (case when ADMs = 1 AND ( coalesce(VHOgood,0) + coalesce(VerbHOPTL,0) + coalesce(VHO,0))  > 0 then 1 else 0 end) end) as CHB,
 SUM(case when ADMs = 1 AND ( coalesce(VHOgood,0) + coalesce(VerbHOPTL,0) + coalesce(VHO,0))  > 0 then 1 else 0 end) as  CSP ,
  SUM(case when ADMs = 1 AND  SignGood = 1 then 1  else 0 end) as CHSS

 , SUM(adms) as VHsn,
SUM(ADMs) as AdmitsTot,


 --SUM(case when ADMs = 1 AND  VHOgood  = 1 then 1 else 0 end) as CHSS,


  SUM(adms) as ChrtAdmSigned,

   Sum(case when EKGrd > 0 then 1 else 0 end) as EKGrdss,Sum(case when EKGdone > 0 then 1 else EKGdone end) EKGs

  , SUM(Case when DConly = 1 AND TRAA is null THEN WEts END) as TOTWTRD, SUM(Case when DConly = 1 and TRAA is null THEN DIs END ) as DIapp4W
                             FROM (

SELECT CM.*,

       CT.TRNAME TRAA,
       CS.SignTm ChartSnTm,
       CV.VerbTm VHOTm,
       COALESCE(CP.ORDPID, 0) DIs,
       COALESCE(CO.ORDSTID, 0) Wets,
       CASE WHEN CM.DISPC IN ('3', '10', '14') THEN 1 ELSE 0 END AS Adms,
       CASE WHEN CM.DISPC IN ('1') THEN 1 ELSE 0 END AS DConly,
       CASE WHEN CM.DISPC IN ('3', '10', '14') THEN
        (CASE WHEN CT.TRNAME IS NULL THEN (CASE WHEN CV.VerbTm is not null THEN 1  ELSE 0  END)
                     ELSE 0  END)  ELSE 0    END AS VHOgood,
       CASE WHEN DISPC IN ('3', '10', '14') THEN                (CASE WHEN CT.TRNAME IS NULL THEN
                        (CASE WHEN DATEDIFF(mi, CM.DEPTM, CS.SignTm) < 15 THEN 1  ELSE 0   END)  ELSE 0  END)
            ELSE 0   END AS Signgood,
       DATEDIFF(mi, CM.DEPTM, CS.SignTm) AS Left2Sign,
       DATEDIFF(mi, CM.DEPTM, CV.VerbTm) AS Left2VO,
       CASE WHEN (CASE WHEN CM.DISPC = 1 AND CP.ORDPID > 0 AND CT.TRNAME IS NULL AND CM.PROVID = CM.LPROVID THEN 1
                       ELSE (CASE WHEN CM.DISPC = 1 AND CT.TRNAME IS NULL AND CP.ORDPID > 0 AND CM.PROVID <> CM.LPROVID THEN 2
                                  ELSE 0  END) END) = 2 THEN CM.LPROVID ELSE CM.PROVID  END as dcDIprovID,

       CASE WHEN CM.DISPC = 1 AND CP.ORDPID > 0 AND CT.TRNAME IS NULL AND CM.PROVID = CM.LPROVID THEN 1
             ELSE (CASE WHEN CM.DISPC = 1 AND CT.TRNAME IS NULL AND CP.ORDPID > 0 AND CM.PROVID <> CM.LPROVID THEN 2
                        ELSE 0
                        END)
             END AS Prov1Lprov2 ,
       CASE WHEN CT.TRNAME IS NULL AND DATEDIFF(mi, CS.SignTm, CM.DEPTM) > 0 THEN 1 ELSE 0 END AS ChrtSignedPTL,
       CASE WHEN CT.TRNAME IS NULL AND CV.VerbTm is not null THEN 1 ELSE 0 END VerbHOPTL,


(
select max(rk) mrk from (
select ROW_NUMBER() OVER (PARTITION BY PAT_ENC_CSN_ID,ORDER_INST ORDER BY OPII ) RK
from

(
select top 100 op.ORDER_PROC_ID OPII,

fed.PAT_ENC_CSN_ID,OP.order_inst
 from ORDER_PROC op join Clarity..F_ED_ENCOUNTERS fed on op.PAT_ENC_CSN_ID = fed.PAT_ENC_CSN_ID
 join Clarity..PATIENT pat on pat.PAT_ID = fed.pat_id and fed.PAT_ENC_CSN_ID = csnm
 where PROC_ID IN('76031','509')   and op.ORDER_INST between ARRTM and DEPTM and RESULT_LAB_ID = '143'
 AND op.future_or_stand is null and op.instantiated_time is not null and coalesce(op.order_status_c, '') <> '4'
  )
  EE )  FF) as   EKGdone
 ,
 (select count(*) mlnn
 from [Clarity].[dbo].[ORDER_NARRATIVE] ona
where ona.ORDER_PROC_ID IN (( SELECT OPP.ORDER_PROC_ID FROM CLARITY..ORDER_PROC OPP WHERE
PAT_ENC_CSN_ID = CSNM and  PROC_ID IN('76031','509')  and oPp.ORDER_INST between ARRTM and DEPTM
)) ) EKGrd,CI.T3F ,VF.VHO

  FROM #mainall CM
          LEFT OUTER JOIN CTE_TRA CT ON CT.CSNTR = CM.CSNM AND CT.RK = 1
          LEFT OUTER JOIN CTE_SIGN CS ON CS.CSNS = CM.CSNM
          LEFT OUTER JOIN CTE_VERB CV ON CV.CSNV = CM.CSNM AND CV.RK = 1
          LEFT OUTER JOIN CTE_PROC CP ON CP.PAT_ENC_CSN_ID = CM.CSNM
          LEFT OUTER JOIN CTE_ORST CO ON CO.PAT_ENC_CSN_ID = CM.CSNM
   LEFT OUTER JOIN CTE_VERBFLO VF ON VF.PAT_ENC_CSN_ID = CM.CSNM and VF.RK = 1
          LEFT OUTER JOIN CTE_IFM CI ON CI.PAT_ENC_CSN_ID = CM.CSNM AND CI.RK = 1

                ) as JJJ                GROUP BY PROVID, MIDID ) as LLL

	where PROVID is not null

----- File: mpox1.rdl -----
--declare @startdt as datetime = '1/1/2023'  ;
--declare @enddt as datetime = '2/1/2023' ;

with cte_dx as (select fed.pat_enc_Csn_id csn, fed.pat_id pid, fed.FIRST_EMERGENCY_DEPARTMENT_ID first_ed, fed.ADT_ARRIVAL_DATE arrival
 from f_ed_encounters fed
join Pat_enc_DX ped on fed.pat_enc_Csn_id = ped.pat_enc_Csn_id
join clarity_edg ce on ped.dx_id = ce.DX_ID
where fed.ADT_ARRIVAL_DTTM between  @startdt and @enddt  and (DX_unique  = '1' or DX_ED_YN like 'Y') and
(ce.CURRENT_ICD10_LIST Like 'B00%' or
ce.CURRENT_ICD10_LIST Like 'B01%' or
ce.CURRENT_ICD10_LIST Like 'B02%' or
ce.CURRENT_ICD10_LIST Like 'B03%' or
ce.CURRENT_ICD10_LIST Like 'B04%' or
ce.CURRENT_ICD10_LIST Like 'B08%' or
ce.CURRENT_ICD10_LIST Like 'R21%' )

)
,
cte_proc as (
select fed.pat_enc_Csn_id csn, fed.pat_id pid, fed.FIRST_EMERGENCY_DEPARTMENT_ID first_ed,fed.ADT_ARRIVAL_DATE arrival
 from f_ed_encounters fed join order_proc op
 on op.PAT_ENC_CSN_ID = fed.PAT_ENC_CSN_ID
 where
 fed.ADT_ARRIVAL_DTTM between  @startdt and @enddt and
 op.proc_id in ('191988','100446','192003','192055')
 )

 select hh.*, datediff(yy,birth_date,arrival) as encage,pat_mrn_id,
 case when first_ed = '3050038' then 'EC'  when first_ed = '3050047' then 'TC'
 when first_ed = '3050218' then 'JC' else 'Oth' end as ED
  from (
 select *,

  (SELECT DX_NAME  + ', ' AS 'data()'   FROM            PAT_ENC_DX INNER JOIN
  PAT_ENC AS JJ ON PAT_ENC_DX.PAT_ENC_CSN_ID = JJ.PAT_ENC_CSN_ID INNER JOIN
CLARITY_EDG ON PAT_ENC_DX.DX_ID = CLARITY_EDG.DX_ID
WHERE        (JJ.PAT_ENC_CSN_ID = csn ) FOR XML PATH('')) as DX_list,

(select top 1 order_proc_id  from order_proc op
  where op.PAT_ENC_CSN_ID = csn and  op.proc_id in ('191988','100446','192003','192055')) as MPOX_order

  from (
 select * from cte_dx
 union
 select * from cte_proc) gg
 group by csn,pid,first_ed,arrival
 ) hh join patient pat on pat.pat_id = pid

----- File: CHH_Delinquent_Charts_4_to_14_day_Report_UCL.rdl -----
with cte_main as (
select top 3350 csn1,cast(Last_Update_TM as varchar(35)) UPD_TM,not_signed,USN,'Possible Deficiency' as NotComplete, NotCompleted,no_MDM,no_HPI,no_exam,no_attest,no_proc_attest,UCL_Filed,ucl2,ucl,
cast(ADT_ARRIVAL_DTTM as varchar(35)) ARR_TM,DISPO,ED_Site,First_Att,Attd_long,mrn,coalesce(mEMAIL2L,'NA') midlevel,
CASE
when len(coalesce(mEMAIL2L,'NA')) > 5 and COALESCE(no_attest,'0') = '0' then mEMAIL2L
when len(coalesce(mEMAIL2L,'NA')) > 5 and First_Att = 'NA' then mEMAIL2L
when len(coalesce(mEMAIL2L,'NA')) > 5 and COALESCE(no_attest,'0') = '1' then EMAIL2L
else (Case when EMAIL2L is null then 'WAYNE.SATZ@TUHS.TEMPLE.EDU' else EMAIL2L end)  end as EMAILL ,APP,sflag
from (
select 'csn-' + cast(csn as varchar(12)) csn1,Last_Update_TM,
COALESCE(UCL,'0') UCL,
COALESCE(not_signed,'0') not_signed,USN,
COALESCE(NotCompleted,'0') NotCompleted,
COALESCE(no_MDM,'0') no_MDM,
COALESCE(no_HPI,'0') no_HPI,
COALESCE(no_exam,'0') no_exam,
COALESCE(no_attest,'0') no_attest,
COALESCE(no_proc_attest,'0') no_proc_attest,
COALESCE(UCL_Filed,'0') UCL_Filed,ucl2,
ADT_ARRIVAL_DTTM,DISPO,
case
when FIRST_EMERGENCY_DEPARTMENT_ID = '3070021' then 'CHH'
 when FIRST_EMERGENCY_DEPARTMENT_ID = '3050047' then 'TC'
when FIRST_EMERGENCY_DEPARTMENT_ID = '3050038' then 'EC'
when FIRST_EMERGENCY_DEPARTMENT_ID = '3050218' then 'JC'  end ED_Site,
First_Att,Attd_long,pMRN,lnameD,	FirstN	,mrn,midlevel,sflag,
(case when left(FirstN,4) like '%RITA%' then 'Rita' else FirstN  end) + '.' + Case when left(lnameD, 4) like 'Del%' then 'DelPortal'
when left(lnameD, 4) like 'CHAI%' then 'Arnold'
when left(lnameD, 4) like 'FRIE%' then 'Friend2'
when left(lnameD, 4) like 'MURP%' then 'Murphy2'
when left(lnameD, 4) like 'MEND%' then 'Mendez2'
when left(lnameD, 4) like 'BECK%' then 'Becker2'
 else lnameD end  + '@TUHS.TEMPLE.EDU'   as EMAIL2L,

 mFirstN + '.' + Case when left(mlnameD, 4) like 'Del%' then 'DelPortal'
when left(mlnameD, 4) like 'CHAI%' then 'Arnold'
 else mlnameD end  + '@TUHS.TEMPLE.EDU'   as mEMAIL2L,APP
 from (
select ww.csn,Last_Update_TM,UCL,not_signed,NotCompleted,no_MDM,no_HPI,no_exam,no_attest,no_proc_attest,


coalesce(not_signed,no_MDM,no_HPI,no_exam,no_attest,no_proc_attest


) sflag, --null is good exc for ucl so made it inverse



(select top 1 UNSIGNED_YN
  from hno_info  where pat_enc_csn_id = csn and ip_note_type_c = '19' order by NOTE_ID desc) USN,ucl2,

UCL_Filed,ADT_ARRIVAL_DTTM,
case when ED_DISPOSITION_C = '1' then 'DC'
when ED_DISPOSITION_C = '2' then 'TRN'
when ED_DISPOSITION_C = '3' then 'ADM'
when ED_DISPOSITION_C = '4' then 'AMA'
when ED_DISPOSITION_C = '8' then 'EXP'
when ED_DISPOSITION_C = '10' then 'OBS'
when ED_DISPOSITION_C = '20' then 'CRC'
else 'OTH' end DISPO,
FIRST_EMERGENCY_DEPARTMENT_ID,COALESCE(First_Att,'NA') First_Att,COALESCE(Attd_long,'NA') Attd_long,pMRN,midlevel,midlevel as APP,
                CASE
                    WHEN LEN(First_Att) > 2 THEN REPLACE(REPLACE(LEFT(First_Att, CHARINDEX(' ', First_Att)), ',', ''), ' ', '')
                    ELSE 'SATZ'
                END AS lnameD,
                CASE
                    WHEN LEN(midlevel) > 2 THEN REPLACE(REPLACE(LEFT(midlevel, CHARINDEX(' ', midlevel)), ',', ''), ' ', '')
                    ELSE 'SATZ'
                END AS mlnameD,
                CASE
                    WHEN CHARINDEX(',', First_Att) > 0 THEN LTRIM(SUBSTRING(First_Att, CHARINDEX(',', First_Att) + 1, LEN(First_Att)))
                    ELSE First_Att
                END AS FirstN,
                CASE
                    WHEN CHARINDEX(',', midlevel) > 0 THEN LTRIM(SUBSTRING(midlevel, CHARINDEX(',', midlevel) + 1, LEN(midlevel)))
                    ELSE midlevel
                END AS mFirstN,
 pat_mrn_ID mrn from (
SELECT
    hh.csn,
   -- MAX(hh.msval) AS msval,
    MAX(hh.Last_Update_TM) AS Last_Update_TM,
        MAX(CASE WHEN hh.metric_id = '88024' THEN hh.msval END) AS UCL,
    MAX(CASE WHEN hh.metric_id = '160649365' THEN hh.msval END) AS not_signed,
    MAX(CASE WHEN hh.metric_id = '160649366' THEN hh.msval END) AS NotCompleted,
    MAX(CASE WHEN hh.metric_id = '160649367' THEN hh.msval END) AS no_MDM,
    MAX(CASE WHEN hh.metric_id = '160649368' THEN hh.msval END) AS no_HPI,
    MAX(CASE WHEN hh.metric_id = '160649369' THEN hh.msval END) AS no_exam,
    MAX(CASE WHEN hh.metric_id = '160659361' THEN hh.msval END) AS no_attest,
    MAX(CASE WHEN hh.metric_id = '160659461' THEN hh.msval END) AS no_proc_attest,
    MAX(CASE WHEN hh.metric_id = '160684249' THEN hh.msval END) AS UCL_Filed,
    MAX(fed.ADT_ARRIVAL_DTTM) AS ADT_ARRIVAL_DTTM,
    MAX(fed.ED_DISPOSITION_C) AS ED_DISPOSITION_C,
    MAX(fed.FIRST_EMERGENCY_DEPARTMENT_ID) AS FIRST_EMERGENCY_DEPARTMENT_ID,
    MAX(cs_att_first.prov_name) AS First_Att,
    MAX(cs_attd_long.prov_name) AS Attd_long,
	MAX(cs_mid.prov_name) AS Midlevel,
	 fed.pat_id pMRN,max(ccucl) ucl2
FROM (
SELECT FIRST_INCLUDE_DTTM,last_update_dttm,rdm.metrics_id metric_id,rdm.METRIC_STRING_VALUE msval,rdm.line line2,rdm.METRIC_LAST_UPD_TM Last_Update_TM,
	rdata.record_id,rmem.line line1,rdata.NETWORKED_ID pidr, rdata.RECORD_CREATION_DT contact_date,networked_CSN csn,



	(select top 1 proc_code1 from (
Select EPT_CSN UCSN
 ,(select top 1 cee.proc_code FROM clarity_EAP cee where cee.proc_id = ucl.procedure_id order by ucl_id desc) proc_code1
   FROM CLARITY_UCL UCL where ucl.EPT_CSN = networked_csn and
    UCL.procedure_id in ('23748','23750','23732','23734','23736','23738','23740','99999','23578') and UCL.Department_id in('3070021')

	 ) pc ) ccucl

   FROM REG_DATA_MEMBERSHP rmem INNER JOIN REGISTRY_DATA_INFO rdata
    ON rmem.RECORD_ID=rdata.RECORD_ID
	left outer join REG_DATA_METRICS rdm on rdata.record_id = rdm.RECORD_ID
	 WHERE rmem.REGISTRY_STATUS_C=1
	and REGISTRY_ID in(100382) and  rdata.RECORD_CREATION_DT between Dateadd(d,-14,getdate()) and Dateadd(d,-4,getdate())
	and metrics_ID in(49364,160649364,49370,82080,88001,88024,160649365,160649366,160649367,160649368,160649369,160659361,160659461,160684249,160688023)

	) hh
	join f_ed_encounters fed on fed.PAT_ENC_CSN_ID = csn
	left outer join DM_ED_ENC dee on dee.pat_enc_Csn_id = csn

LEFT JOIN clarity_ser cs_att_first ON cs_att_first.prov_id = fed.FIRST_ED_ATTEND_PROV_ID
LEFT JOIN clarity_ser cs_attd_long ON cs_attd_long.prov_id = fed.LONGEST_ED_ATTEND_PROV_ID
LEFT JOIN clarity_ser cs_mid ON cs_mid.prov_id = dee.KEY_MIDLEVEL_ID
where fed.FIRST_EMERGENCY_DEPARTMENT_ID in ('3070021')  group by hh.csn,fed.pat_id
) WW join patient pat on pat.pat_id = pMRN
) NN where sflag is not null or ucl2 is null or UCL_Filed = '0'
) KKF

 where
ucl2 is null or (
 (case when len(coalesce(mEMAIL2L,'NA')) > 5 and no_MDM = '1' and not_signed ='0' and no_exam = '0' and no_attest = '0' then 1 else
(case when no_MDM = '1'  and not_signed ='0' and no_exam = '0' and no_attest = '0' and no_proc_attest = '0' then 1 else
 (case when coalesce(First_Att,mEMAIL2L,'NA' ) = 'NA' then 1 else (case when NotCompleted = '0' and no_attest = '2' then 0 else
 (case when NotCompleted = '0' then 1 else (case when not_signed ='1' and USN is NULL and no_MDM = '0'  and no_exam = '0' and no_attest = '0' and no_proc_attest = '0'
 then 1 else 0 end) end) end
 ) end) end) end  = 0)
 )

 -- and (First_Att like '%deangel%' or First_Att like '%satz%' or First_Att like '%king%' or First_Att like '%labor%' or First_Att like '%wald%' or First_Att like '%Allan%' or First_Att like '%schwell%')
 ),
 CTE_EMAIL as (
 select emaill EML from CTE_main cm group by emaill
 )
 ,CTE_MID as (
  select midlevel EML from CTE_main cmm where midlevel not like 'NA' group by midlevel
 ),
 cte_emal as (

    SELECT '1' AS EML,
           (
               SELECT EML + ';'
               FROM (
                   SELECT EML FROM CTE_EMAIL
                   UNION
                   SELECT EML FROM CTE_MID
               ) AS SubQuery
               FOR XML PATH('')
           ) AS emlData

 )

 select *, (select top 1 emlData from cte_emal cme) EMLALL
 from cte_main cmm where ARR_TM < dateadd(d,-3,getdate()) and First_Att not like 'NA'

----- File: VulgamSSRSallmethadone.rdl -----
WITH
CTE_1 AS (SELECT        PAT_ID AS ENCID2, PAT_ENC_CSN_ID AS CSNID2, Contact_DAte, PE.DEPARTMENT_ID as PE_DEPID,ADT_ARRIVAL_TIME, DISPO
                                     FROM            dbo.PAT_ENC PE LEFT OUTER JOIN
									 (SELECT        PAT_ID AS ENCID, PAT_ENC_CSN_ID AS CSNID, ADT_ARRIVAL_TIME, DEPARTMENT_ID as EDDEPT, ED_DISPOSITION_C AS DISPO
                                     FROM            dbo.PAT_ENC_HSP
                                     WHERE        (ED_DISPOSITION_C = 1) AND (ADT_ARRIVAL_TIME BETWEEN @STDT AND @ENDDT) AND
                                                              (DEPARTMENT_ID IN ('3050038', '3050047'))) PEH ON PE.PAT_ENC_CSN_ID = PEH.CSNID



                                     WHERE        (ENC_TYPE_C IN(3,101)) AND (CONTACT_DATE BETWEEN @STDT AND @ENDDT)
                                                              ),
 CTE_MedsRx AS
    (SELECT        PAT_ENC_CSN_ID AS CSNIDB, ORDERING_DATE,DESCRIPTION med, ORDER_CLASS_C,AUTHRZING_PROV_ID as AuPROVID
      FROM            dbo.ORDER_MED
      WHERE        (ORDER_CLASS_C IN ('1', '12')) AND (ORDERING_DATE BETWEEN @STDT AND @ENDDT) AND
                                ((DESCRIPTION LIKE '%BUPRENORPH%') or (DESCRIPTION LIKE '%methadone%'))  ),

CTE_PATMRN AS
    (SELECT        PAT_ID AS PID, PAT_MRN_ID AS MRN
      FROM            dbo.PATIENT),
 CTE_FU AS
    (SELECT        PAT_ENC_CSN_ID AS FUCSN, ED_FUP_DEPT_ID AS FUID
      FROM            dbo.ED_FOLLOWUP_INFO),
 CTE_DEP AS
    (SELECT        DEPARTMENT_NAME, DEPARTMENT_ID AS DEPT_ID
      FROM            dbo.CLARITY_DEP)
----

 SELECT   CSNIDB,  Buprenorphine,med ,RXer,
(select top 1  dateDiff(mi,adt_arrival_time,ed_departure_time) LOS  FROM            dbo.PAT_ENC_HSP ph where
 ph.pat_enc_Csn_id = CSNIDB) as EDLOS,


(SELECT        BILL_NUM
                                                          FROM            dbo.PAT_ENC_2
                                                          WHERE        (PAT_ENC_CSN_ID = CSNIDB)) as ACCTNUM

 , Coalesce(P_Site,'NA') as Site, PE_DEPID, CONTACT_DATE, ORDERING_DATE, ORDER_CLASS_C,MRN, FUID,


                                  (SELECT        TOP (1) DEPARTMENT_NAME
                                    FROM            CTE_DEP AS CTE_DEP_1
                                    WHERE        (DEPT_ID = FUID)) AS DName

     FROM
(

SELECT   *,     CASE WHEN ORDER_CLASS_C = 1 THEN 'Given at Facility' WHEN ORDER_CLASS_C = 12 THEN 'Prescribed' ELSE 'oth' END AS Buprenorphine,
                                      (Select top 1 DEPARTMENT_NAME as DepName from Clarity..CLarity_DEP CD  where CD.DEPARTMENT_ID = PE_DEPID) AS P_Site,
(Select prov_name from clarity_SER SER where ser.PRov_ID = auprovid) as RXer
									  --,ORDERING_DATE,  CONTACT_DATE, MRN, FUID
                               FROM            (SELECT    MRX.med,    MRX.CSNIDB, MRX.ORDERING_DATE, MRX.ORDER_CLASS_C, CONTACT_DATE, EDFEB.PE_DEPID,MRX.AuPROVID,
                                                                                       (SELECT        MRN
                                                                                         FROM            CTE_PATMRN AS CTE_PATMRN_1
                                                                                         WHERE        (PID = EDFEB.ENCID2)) AS MRN, CFU.FUID
  FROM            CTE_MedsRx AS MRX
  INNER JOIN
     CTE_1 AS EDFEB ON MRX.CSNIDB = EDFEB.CSNID2 LEFT OUTER JOIN
 CTE_FU AS CFU ON CFU.FUCSN = EDFEB.CSNID2) AS DDD

 ) as DFD
 GROUP BY
  CSNIDB,  Buprenorphine,med, P_Site, PE_DEPID, CONTACT_DATE, ORDERING_DATE, ORDER_CLASS_C,MRN, FUID,rxer


