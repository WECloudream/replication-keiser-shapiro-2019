* ============================================================
* 01_maps.do - Map Data Export
* Keiser & Shapiro (2019) - Clean Water Act Replication
* ============================================================
* Exports facility and monitor locations for ArcGIS mapping.
* Output: latlon_wwtf.dbf, latlon_stations.dbf
* ============================================================

cap pr drop mapWwtf
pr de mapWwtf
	u "${data}/cwns/cwns_formap.dta", clear
	ren id_facility id_fac
	export dbase using "${results}/maps/latlon_wwtf.dbf", replace
end

cap pr drop mapMonitors
pr de mapMonitors
	u "${data}/combined/stations_formap.dta", clear
	export dbase using "${results}/maps/latlon_stations.dbf", replace
end

mapWwtf
mapMonitors