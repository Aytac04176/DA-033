--UnitPrice*Quantity*(1-Discount)
--CTE-lər mürəkkəb sorğuları sadələşdirir,oxunmasını asanlaşdırır və eyni sorğu daxilində bir neçə dəfə təkrarlana bilər.
--Alt sorğular adətən bir dəfə istifadə olunur,təkrarlanan əməliyyatlar üçün daha az səmərəli ola bilər.CTE dəfələrlə istifadə oluna bilər.
--Mürəkkəb sorğular üçün oxunaqlılığı artırır.

--1.Hər sifarişin ümumi gəlirini hesablayan CTE
with OrderRevenue as (
SELECT
o.OrderID,
SUM(UnitPrice*Quantity*(1-Discount)) as TotalRevenue
from Orders o join "Order Details" od
on o.OrderID=od.OrderID
    GROUP BY o.OrderID
)
SELECT * from OrderRevenue;

--2.Hər ayın ümumi gəlirini və sifariş sayını hesablayan CTE
with MonthlyRevenue as (
SELECT
strftime('%Y-%m', o.OrderDate) AS OrderMonth,
count(DISTINCT o.OrderID) as count_order,
SUM(UnitPrice*Quantity*(1-Discount)) as TotalRevenue
from Orders o join "Order Details" od
on o.OrderID=od.OrderID
  GROUP BY   strftime('%Y-%m', o.OrderDate) )
SELECT * from MonthlyRevenue;

--3.Hər müştərinin ümumi gəlirini hesablayan CTE
with cte as (
SELECT
c.CompanyName,
c.CustomerID,
SUM(UnitPrice*Quantity*(1-Discount)) as TotalRevenue
from Customers c join orders o
on c.CustomerID=o.CustomerID
join "Order Details" od
on o.OrderID=od.OrderID
group by c.CompanyName,   c.CustomerID
)
select * from cte;

--4.Sonra iki CTE-ni birləşdirən bir sorğu yaz (məsələn hər müştərinin gəliri və onun ölkəsinin ortalama müştəri gəliri).
with CustomerRevenue as (
    select
        c.Country,
        c.CompanyName,
        c.CustomerID,
        SUM(UnitPrice * Quantity * (1 - Discount)) as TotalRevenue
    from Customers c
    join Orders o
        on c.CustomerID = o.CustomerID
    join "Order Details" od
        on o.OrderID = od.OrderID
    group by c.CompanyName, c.CustomerID, c.Country), 
	AverageCountry as (
    select 
        Country,
        avg(TotalRevenue) as AvgRevenue
    from CustomerRevenue
    group by Country
)select
    cr.CompanyName,
    cr.Country,
    cr.TotalRevenue,
    ca.AvgRevenue
from CustomerRevenue cr
join AverageCountry ca
    on cr.Country = ca.Country;

--Hissə 3: Window Funksiyaları Anlayışı
--Hər ikisi məlumatlar üzərində hesablama aparmağa imkan verir, amma işləmə qaydaları fərqlidir.Group by eyni məlumatları bir qrupda birləşdirir və hər qrup üçün bir nəticə göstərir.
--over isə sətirləri birləşdirmir. Hesablama aparır, amma əvvəlki sətirləri olduğu kimi saxlayır.
--Window funksiyası sətirləri birləşdirib azaltmır. Sadəcə mövcud sətirlərin üzərində hesablama aparır və hesablanmış nəticəni əlavə sütun kimi göstərir.
--Məsələn, müştərinin 3 sifarişi varsa, nəticədə yenə 3 sətir olacaq. Sadəcə hər üç sətirdə həmin müştərinin ümumi gəliri görünəcək.
--Partition by məlumatları müəyyən sütuna görə qruplara ayırır. Məsələn, partition by CustomerID yazsaq, hər müştərinin məlumatları ayrıca hesablanır.
--Order by həmin qrup daxilində məlumatları müəyyən ardıcıllıqla sıralayır. Məsələn, sifariş tarixini artan sıra ilə düzsək, əvvəl köhnə sifariş, sonra yeni sifariş gələcək.

--Hissə 4: Sıralama
--Row Number()hər sətrə fərqli nömrə verir,Rank() bərabər dəyərlərə eyni sıra nömrəsi verir, növbəti sırada boşluq yaranır.
--Dense_Rank() bərabər dəyərlərə eyni sıra nömrəsi verir və növbəti sırada boşluq yaratmır.
--Nümunə
SELECT
    UnitPrice,
	Row_number() over(order by UnitPrice) sira1,
	Rank() over(order by UnitPrice) sira2,
	dense_rank() over(order by UnitPrice) sira3
FROM Products
order by UnitPrice ;


--Hər kateqoriyada gəlirə görə ilk 3 məhsul
select * from(
select 
c.CategoryID,
c.CategoryName,
p.ProductID,
p.ProductName,
SUM(od.UnitPrice * od.Quantity * (1 - od.Discount)) as TotalRevenue,
Row_number() over(partition by c.CategoryID order by SUM(od.UnitPrice * od.Quantity * (1 - od.Discount))  desc  ) as  sira
from Categories c join Products p 
on c.CategoryID=p.CategoryID 
join "Order Details" od
on p.ProductID=od.ProductID
group by c.CategoryID,c.CategoryName,p.ProductID,p.ProductName) as t 
where sira<=3;

--Hər ölkədə ən çox xərcləyən müştəri
select * from(
select 
c.Country,
c.CompanyName,
SUM(od.UnitPrice * od.Quantity * (1 - od.Discount)) as TotalRevenue,
row_number() over(partition by c.Country order by SUM(od.UnitPrice * od.Quantity * (1 - od.Discount)) desc) as sira 
from Customers c  join Orders o
on c.CustomerID=o.CustomerID
 join "Order Details" od
on o.OrderID=od.OrderID
group by c.Country,c.CompanyName) as t
where sira=1;

--Hər işçinin satdığı ən böyük sifariş
SELECT * from (
SELECT
e.EmployeeID,
e.FirstName,
o.OrderID,
SUM(od.UnitPrice * od.Quantity * (1 - od.Discount)) as TotalRevenue,
row_number() over(partition by e.EmployeeID order by SUM(od.UnitPrice * od.Quantity * (1 - od.Discount)) desc) as sira
from employees e join orders o
on e.EmployeeID=o.EmployeeID
join "Order Details" od
on o.OrderID=od.OrderID
group by e.EmployeeID,e.FirstName,o.OrderID ) as t
where sira=1


--Hər ayın gəliri, əvvəlki ayın gəliri və ay-üstü-ay dəyişmə faizi (ilk ay üçün dəyərin niyə boş çıxdığını izah et)
select
strftime('%Y-%m', o.OrderDate) as OrderMonth,
sum(od.UnitPrice * od.Quantity * (1 - od.Discount)) as TotalRevenue,
lag(sum(od.UnitPrice * od.Quantity * (1 - od.Discount)))
over(order by strftime('%Y-%m', o.OrderDate)) as PreviousMonthRevenue,
(
    sum(od.UnitPrice * od.Quantity * (1 - od.Discount))
    - lag(sum(od.UnitPrice * od.Quantity * (1 - od.Discount)))
      over(order by strftime('%Y-%m', o.OrderDate))
)
* 100.0 /
nullif(
    lag(sum(od.UnitPrice * od.Quantity * (1 - od.Discount)))
    over(order by strftime('%Y-%m', o.OrderDate)),
    0
) as MoM_Percentage
from "Order Details" od
join Orders o
on od.OrderID = o.OrderID
group by strftime('%Y-%m', o.OrderDate)
order by OrderMonth;

--2012-07 bazada olan ilk aydır.Lag özündən əvvəlki sətrin gəlirini axtarır.Ondan əvvəlki ayın məlumatı olmadığı üçün NULL qaytarır.

--Hər müştərinin hər sifarişi üçün əvvəlki sifarişdən neçə gün keçdiyi 
select 
CustomerID,
OrderID,
OrderDate,
lag(OrderDate) over(partition by CustomerID order by orderDate) as PreviousOrderDate,
julianday(OrderDate)-julianday(lag(OrderDate) over(partition by CustomerID order by orderDate)) as DaysBetweenOrders
from orders 
order by CustomerID,OrderDate;

--Müştərilərin təkrar alış intervalının ortalaması (gün ilə). Ən sadiq 5 müştəri hansılardır?
SELECT 
CustomerID,
avg(DaysBetweenOrders) as AvgDaysBetweenOrders 
from(
select 
CustomerID,
OrderID,
OrderDate,
lag(OrderDate) over(partition by CustomerID order by orderDate) as PreviousOrderDate,
julianday(OrderDate)-julianday(lag(OrderDate) over(partition by CustomerID order by orderDate)) as DaysBetweenOrders
from orders ) 
group by CustomerID
order by AvgDaysBetweenOrders
LIMIT 5;

--Aylıq gəlirin yığılan cəmi (running total) hər il üçün ayrıca
with MonthlyRevenue as (
    select
        strftime('%Y', o.OrderDate) as OrderYear,
        strftime('%Y-%m', o.OrderDate) as OrderMonth,
        sum(od.UnitPrice * od.Quantity * (1 - od.Discount)) as TotalRevenue
    from Orders o
    join "Order Details" od
    on o.OrderID = od.OrderID
    group by strftime('%Y-%m', o.OrderDate)
)
select
    OrderYear,
    OrderMonth,
    TotalRevenue,
    sum(TotalRevenue) over(
        partition by OrderYear
        order by OrderMonth
        rows between unbounded preceding and current row
    ) as RunningTotal
from MonthlyRevenue
order by OrderMonth;

--3 aylıq hərəkətli ortalama. ROWS BETWEEN ifadəsinin nə etdiyini izah et
--İlk ay və ikinci ay üçün hərəkətli ortalamanın niyə təhrif oluna biləcəyini bir cümlə ilə yaz
with MonthlyRevenue as (
    select
        strftime('%Y', o.OrderDate) as OrderYear,
        strftime('%Y-%m', o.OrderDate) as OrderMonth,
        sum(od.UnitPrice * od.Quantity * (1 - od.Discount)) as TotalRevenue
    from Orders o
    join "Order Details" od
    on o.OrderID = od.OrderID
    group by strftime('%Y-%m', o.OrderDate)
)
select
    OrderYear,
    OrderMonth,
    TotalRevenue,
    avg(TotalRevenue) over(
        partition by OrderYear
        order by OrderMonth
        rows between 2 preceding and current row
    ) as AvgRevenue3Months
from MonthlyRevenue
order by OrderMonth;

--rows between hesablamaya hansı sətrlərin əlavə ediləcəyini müəyyən edir.Məsələn yuxarıdakı kodda 2 preceding cari aydan əvvəlki 2 ayı götürür
--current row cari ayıda əlavə edir.Yanvar və fevral aylarında əvvəlki iki ayın məlumatı olmadığı üçün ortalama 3 ay əvəzinə daha az ayın məlumatı əsasında hesablanır.

--NTILE(4) ilə müştəriləri gəlirə görə 4 qrupa böl. Hər qrup üçün müştəri sayını, ümumi gəliri və gəlirdəki faiz payını göstər
with CustomerRevenue as (
SELECT
c.CustomerID,
c.CompanyName,
sum(od.UnitPrice * od.Quantity * (1 - od.Discount)) as TotalRevenue
   from Customers c
    join Orders o
    on c.CustomerID = o.CustomerID
    join "Order Details" od
    on o.OrderID = od.OrderID
    group by c.CustomerID, c.CompanyName),
CustomerGroups as (
    select
        *,
        ntile(4) over(order by TotalRevenue desc) as RevenueGroup
    from CustomerRevenue)
select
    RevenueGroup,
    count(*) as CustomerCount,
    sum(TotalRevenue) as GroupRevenue,
    round(sum(TotalRevenue) * 100.0 /(select sum(TotalRevenue) from CustomerRevenue),2) as RevenuePercentage
from CustomerGroups
group by RevenueGroup
order by RevenueGroup;

--Pareto analizi: müştəriləri gəlirə görə azalan sırala, yığılan faiz payını hesabla. 
--Gəlirin 80%-ni neçə müştəri verir? Bu, müştərilərin neçə faizidir? "80/20 qaydası" bu dataset-də doğrudurmu?
with CustomerRevenue as (
    select
        c.CompanyName,
        c.CustomerID,
        sum(od.UnitPrice * od.Quantity * (1 - od.Discount)) as TotalRevenue
    from Customers c
    join Orders o
    on c.CustomerID = o.CustomerID
    join "Order Details" od
    on o.OrderID = od.OrderID
    group by c.CompanyName, c.CustomerID),
RunningTotal as (
    select
        *,
        sum(TotalRevenue) over(
            order by TotalRevenue desc
            rows between unbounded preceding and current row
        ) as RunningRevenue
    from CustomerRevenue),
ParetoAnalysis as (
    select
        *,
        round(
            RunningRevenue * 100.0 /
            sum(TotalRevenue) over(),
            2
        ) as CumulativePercentage
    from RunningTotal
)
select *
from ParetoAnalysis
order by TotalRevenue desc;

--Pareto analizinin nəticəsinə əsasən, ümumi gəlirin 80%-dən çoxunu 73 müştəri təmin edir. Bu, bütün 91 müştərinin 80.22%-ni təşkil edir. 
--Buna görə də Northwind dataset-ində klassik 80/20 qaydası müşahidə olunmur.

--Hissə 8
select
    e.EmployeeID,
    e.FirstName as EmployeeName,
    m.FirstName as ManagerName
from Employees e
left join Employees m
on e.ReportsTo = m.EmployeeID;

--Hissə 9: Tapıntılar
--1.Côte de Blaye məhsulunun gəliri 53265895.235-dir. İkinci yerdə olan Ipoh Coffee məhsulunun gəliri isə 9333374.7-dir.
--Côte de Blaye məhsulu digər lider məhsullarla müqayisədə xeyli yüksək gəlir gətirir.
--Bu məhsulun ehtiyatına və satış davamlılığına xüsusi diqqət yetirilməsi tövsiyə olunur.

--2.91 müştəridən 73-ü, yəni 80.22%-i ümumi gəlirin 80%-dən çoxunu təmin edir.
--Gəlir yalnız az sayda müştəridən asılı deyil. Müştərilərin böyük hissəsi şirkətin gəlirinə töhfə verir. 
--Buna görə də 80/20 qaydası bu dataset-də özünü doğrultmur.
--Müştəri bazasını qorumaq, müntəzəm müştərilər üçün fərdi təkliflər hazırlamaq tövsiyə olunur.

--3.9 işçi arasında ən yüksək gəlirli sifariş Steven-a məxsusdur — 73431.42. Ən aşağı göstərici isə Anne — 67459.35 təşkil edir.
--İşçilərin ən yüksək gəlirli sifarişləri bir-birinə yaxın məbləğlərdədir. Bu, onların böyük sifarişlər üzrə satış nəticələrinin oxşar olduğunu göstərir.
-- İşçilərin satış performansını mütəmadi izləmək və yüksək gəlirli sifarişlər əldə edən əməkdaşların uğurlu təcrübələrini digər əməkdaşlarla bölüşmək tövsiyə olunur.