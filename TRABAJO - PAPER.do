****************************************
***********TRABAJO**********************
//CURSO: ESPECIALIZACIÓN EN INDICADORES 
//ALUMNA: ANGELA MARÍA SAAVEDRA VITE
****************************************


*****************************************
//Filtramos nuestra población objetivo//
*****************************************
clear all
cd "D:\CURSO DE INDICADORES\TRABAJO\TRABAJO-BASES DE DATOS"
use enaho01a-2020-400.dta, clear

//Hacemos el merge con los modulos 200,300 y 500
merge 1:1 aÑo mes conglome vivienda hogar codperso using enaho01-2020-200.dta, nogen
merge 1:1 aÑo mes conglome vivienda hogar codperso using enaho01a-2020-300.dta, nogen
merge 1:1 aÑo mes conglome vivienda hogar codperso using enaho01a-2020-500.dta, nogen
merge m:1 aÑo mes conglome vivienda hogar using sumaria-2020, nogen // nivel de hogares (de muchos a 1 --> m:1)
//Filtramos nuestra base: 
keep if p208a >= 18  // Mayores de 18 años
keep if p401 == 1  //Padece de alguna enfermedad crónica
keep if p4023 != . // v.DEPENDIENTE (RECAIDA)
*Eliminamos missings en educación y autoidentificación etnica 
drop if missing(p301a) | missing(p558c)
save base_filtrada_cdr.dta, replace
count
**************************
//CREACIÓN DE VARIABLES//
**************************

//1. Variable dependiente: Recaída de enfermedad crónica
gen recaida = .
replace recaida = 1 if p4023 == 1  // Sí presentó recaída
replace recaida = 0 if p4023 == 0   // No presentó recaída
label define recaida_DEC 0 "No recaída" 1 "Recaída"
label values recaida recaida_DEC
label var recaida "¿En las últimas 4 semanas, presentó alguna recaída de enfermedad crónica?"

//2. Sexo
gen sexo = .
replace sexo = 0 if p207 == 1   // Hombre
replace sexo = 1 if p207 == 2   // Mujer
label define sexo_lbl 0 "Hombre" 1 "Mujer"
label values sexo sexo_lbl
label var sexo "Sexo del entrevistado"

//3. Grupo de edad
gen edad_grupo = .
replace edad_grupo = 1 if p208a >= 18 & p208a <= 29
replace edad_grupo = 2 if p208a >= 30 & p208a <= 39
replace edad_grupo = 3 if p208a >= 40 & p208a <= 49
replace edad_grupo = 4 if p208a >= 50 & p208a <= 59
replace edad_grupo = 5 if p208a >= 60
label define edad_lbl 1 "18-29" 2 "30-39" 3 "40-49" 4 "50-59" 5 "60 o más"
label values edad_grupo edad_lbl
label var edad_grupo "Grupo de edad"

//4. Nivel educativo
gen educacion = .
replace educacion = 1 if p301a <= 4          // Hasta primaria
replace educacion = 2 if p301a >= 5 & p301a <= 6 // Secundaria
replace educacion = 3 if p301a >= 7             // Superior
label define educ_lbl 1 "Primaria o menos" 2 "Secundaria" 3 "Terciaria"
label values educacion educ_lbl
label var educacion "Nivel educativo"

//5. Estado civil

gen pareja = .
replace pareja = 0 if inlist(p209,3,4,5, 6) // Soltero, separado, viudo, divorciado
replace pareja = 1 if inlist(p209,1, 2) // Casado, conviviente
label define pareja_lbl 0 "Sin pareja" 1 "Con pareja"
label values pareja pareja_lbl
label var pareja "Estado civil"

//6. Etnicidad
gen nativo = .
replace nativo = 1 if inlist(p558c, 1, 2, 3) // Quechua, Aymara, nativo o indigena amazónico
replace nativo = 0 if inlist(p558c, 4,5,6, 7, 8, 9) // Mestizo, blanco,negro,moreno afro, otro no nativo, etc.
label define nativo_lbl 0 "No nativo" 1 "Nativo"
label values nativo nativo_lbl
label var nativo "Autoidentificación étnica"

//7.limitación física/psicológica/cognitiva
gen limitacion = 0
replace limitacion = 1 if ///
    p401h1 == 1 | ///
    p401h2 == 1 | ///
    p401h3 == 1 | ///
    p401h4 == 1 | ///
    p401h5 == 1 | ///
    p401h6 == 1

label define limit_lbl 0 "No" 1 "Sí"
label values limitacion limit_lbl
label var limitacion "Limitación física/psicológica/cognitiva"

//8. Quintil de gasto per cápita
recode pobreza (1/2=1 "Pobre") (3=0 "No pobre"), gen(pobre)
gen gpc= gashog2d/(12*mieperho)
xtile quintil = gpc, nq(5)
label define quintil_lbl 1 "Más pobre" 2 "Pobre" 3 "Medio" 4 "Rico" 5 "Más rico"
label values quintil quintil_lbl
label var quintil "Quintil de gasto per cápita del hogar"


//9.Tiene seguro médico
gen seguro = 0
replace seguro = 1 if ///
    p4191 == 1 | ///
    p4192 == 1 | ///
    p4193 == 1 | ///
    p4194 == 1 | ///
    p4195 == 1 | ///
    p4196 == 1 | ///
    p4197 == 1 | ///
    p4198 == 1

label define seguro_lbl 0 "No" 1 "Sí"
label values seguro seguro_lbl
label var seguro "Afiliación a seguro de salud"

//10.Región natural de residencia
codebook dominio
tab dominio 
generate reg_nat=1 if dominio<=3 | dominio==8
replace reg_nat=2 if dominio>3 & dominio<7
replace reg_nat=3 if dominio==7
label var reg_nat "región natural"
label def reg_nat 1 "Costa" 2 "Sierra" 3 "Selva"
label values reg_nat reg_nat

//11.Zona de residencia
gen amb_geo=1 if dominio==8
replace amb_geo=1 if estrato>=1 & estrato<=5
replace amb_geo=2 if estrato>5

label var amb_geo "ámbito geográfico"
label def amb_geo 1 "urbano" 2 "rural"
label values amb_geo amb_geo

//MODELO POISSON
poisson recaida i.sexo i.edad_grupo i.educacion i.pareja i.nativo ///
    i.limitacion i.quintil i.seguro i.reg_nat i.amb_geo, vce(robust) irr




