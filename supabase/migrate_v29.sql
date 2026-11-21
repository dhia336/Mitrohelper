-- v0.57: organisation only. Brings the repo in line with station edits made directly in the production DB (export stations_rows.sql, 122 rows).
-- 1) Arabic names: line 2 pos 80 'Cité Sportive', line 2 pos 100 'Cité des Sciences', TGM pos 20 'Le Bac'.
-- 2) Line 3 gets Mefteh Saadallah (pos 73) and Rommana (pos 76) between Bab Saadoun and Campus Manar (same names as line 5 = interchange).
-- Keyed by (line_id,pos), no ids. Safe to re-run; a DB that already has these edits is unchanged.
update stations set ar='الحي الرياضي (ملعب المنزه)' where line_id='2' and pos=80  and fr='Cité Sportive'      and ar is distinct from 'الحي الرياضي (ملعب المنزه)';
update stations set ar='الفل (مدينة العلوم)'        where line_id='2' and pos=100 and fr='Cité des Sciences' and ar is distinct from 'الفل (مدينة العلوم)';
update stations set ar='البطاح'                     where line_id='TGM' and pos=20 and fr='Le Bac'           and ar is distinct from 'البطاح';
insert into stations(line_id,pos,ar,fr,en)
select v.* from (values
  ('3',73,'مفتاح سعد الله','Mefteh Saadallah','Mefteh Saadallah'),
  ('3',76,'الرمانة','Rommana','Rommana')
) v(line_id,pos,ar,fr,en)
where not exists (select 1 from stations s where s.line_id=v.line_id and lower(s.fr)=lower(v.fr));
