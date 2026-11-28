-- Transaction-only test on a clean, seeded local database.
begin;
insert into private.invites(digest,kind,student_id,expires_at)
values(encode(extensions.digest('ABCDEF123456','sha256'),'hex'),'device',
       '00000000-0000-4000-8000-000000000201',now()+interval '10 minutes');
do $$
declare first_op uuid; second_op uuid; n integer; digest text:=encode(extensions.digest('ABCDEF123456','sha256'),'hex');
begin
 if has_function_privilege('authenticated','public.reserve_device_code(text)','execute')
 or has_function_privilege('anon','public.finish_device_code(uuid)','execute')
 or has_function_privilege('service_role','public.redeem_device_code(text)','execute') then
   raise exception 'Device-code administration must use the new service-only protocol';
 end if;
 select operation into first_op from public.reserve_device_code('abcdef123456');
 if first_op is null then raise exception 'Code not reserved'; end if;
 select count(*) into n from public.reserve_device_code('ABCDEF123456');
 if n<>0 then raise exception 'A concurrent redemption obtained the same code'; end if;
 perform public.release_device_code(first_op);
 select operation into second_op from public.reserve_device_code('ABCDEF123456');
 if second_op is null or second_op=first_op then raise exception 'Code was not retryable'; end if;
 if public.finish_device_code(first_op) then raise exception 'Released lease could consume a code'; end if;
 update private.device_code_leases set expires_at=clock_timestamp()-interval '1 second' where operation=second_op;
 if public.finish_device_code(second_op) then raise exception 'Expired lease could consume a code'; end if;
 select operation into first_op from public.reserve_device_code('ABCDEF123456');
 if first_op is null then raise exception 'Expired lease prevented retry'; end if;
 if not public.finish_device_code(first_op) then raise exception 'Valid reservation did not finish'; end if;
 select count(*) into n from public.reserve_device_code('ABCDEF123456');
 if n<>0 then raise exception 'A used code was replayed'; end if;
end $$;
rollback;
