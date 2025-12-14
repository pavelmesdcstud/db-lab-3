-- 1. most popular rental film for each year
select distinct on (f.release_year) f.release_year,
    f.title,
    count(r.rental_id) as count
from film f
         join inventory i on f.film_id = i.film_id
         join rental r on i.inventory_id = r.inventory_id
group by f.release_year, f.title
order by f.release_year, count desc;

-- 2. top 5 comedy actors
select a.first_name, a.last_name, count(*) as count
from actor a
         join film_actor fa on a.actor_id = fa.actor_id
         join film_category fc on fa.film_id = fc.film_id
         join category c on fc.category_id = c.category_id
where c.name = 'Comedy'
group by a.actor_id
order by count desc
limit 5;

-- 3. actors who have not starred in action films
select first_name, last_name
from actor
where actor_id not in (select distinct fa.actor_id
                       from film_actor fa
                                join film_category fc on fa.film_id = fc.film_id
                                join category c on fc.category_id = c.category_id
                       where c.name = 'Action');

WITH FilmRentalCounts AS (SELECT c.name AS genre,
                              f.title,
                              COUNT(r.rental_id) AS rental_count,
                                      row_number() OVER (
                                  PARTITION BY c.name
                                  ORDER BY COUNT(r.rental_id) DESC
                                  ) AS genre_rank
                          FROM category c
                                   JOIN film_category fc ON c.category_id = fc.category_id
                                   JOIN film f ON fc.film_id = f.film_id
                                   JOIN inventory i ON f.film_id = i.film_id
                                   JOIN rental r ON i.inventory_id = r.inventory_id
                          GROUP BY c.name,
                              f.title)
SELECT genre,
    title,
    rental_count
FROM FilmRentalCounts
WHERE genre_rank <= 3
ORDER BY genre,
    rental_count DESC;

-- 5. films released per year and cumulative total
select release_year,
    count(*) as count,
    (select count(*) from film f2 where f2.release_year <= f1.release_year) as cumulative
from film f1
group by release_year
order by release_year;

-- 6. monthly stats for animation films
select to_char(rental_date, 'YYYY-MM') as month,
    cast(sum(case when c.name = 'Animation' then 1 else 0 end) as float) / count(*) *
    100 as percentage
from rental r
         join inventory i on r.inventory_id = i.inventory_id
         join film_category fc on i.film_id = fc.film_id
         join category c on fc.category_id = c.category_id
group by to_char(rental_date, 'YYYY-MM')
order by month;

-- 7. actors with more action films than drama
select a.first_name, a.last_name
from actor a
where (select count(*)
       from film_actor fa
                join film_category fc on fa.film_id = fc.film_id
                join category c on fc.category_id = c.category_id
       where fa.actor_id = a.actor_id and c.name = 'Action') > (select count(*)
                                                                from film_actor fa
                                                                         join film_category fc on fa.film_id = fc.film_id
                                                                         join category c on fc.category_id = c.category_id
                                                                where fa.actor_id = a.actor_id and c.name = 'Drama');

-- 8. top 5 customers spending most on comedy
select c.first_name, c.last_name, sum(p.amount) as total
from customer c
         join payment p on c.customer_id = p.customer_id
         join rental r on p.rental_id = r.rental_id
         join inventory i on r.inventory_id = i.inventory_id
         join film_category fc on i.film_id = fc.film_id
         join category cat on fc.category_id = cat.category_id
where cat.name = 'Comedy'
group by c.customer_id
order by total desc
limit 5;

-- 9. street types
select substring(address from '[^ ]+$') as street_type, count(*)
from address
group by street_type
order by count(*) desc;

-- 10. movie ratings and counts
SELECT RankedCategories.rating::text AS mpaa_rating,
    (SELECT COUNT(*) FROM film WHERE film.rating = RankedCategories.rating) AS total_films,
    MAX(CASE WHEN RankedCategories.rn = 1
                 THEN RankedCategories.category_name || ': ' ||
                      RankedCategories.category_count END) AS category1,
    MAX(CASE WHEN RankedCategories.rn = 2
                 THEN RankedCategories.category_name || ': ' ||
                      RankedCategories.category_count END) AS category2,
    MAX(CASE WHEN RankedCategories.rn = 3
                 THEN RankedCategories.category_name || ': ' ||
                      RankedCategories.category_count END) AS category3

FROM (SELECT rating,
          category_name,
          category_count,
                  ROW_NUMBER()
                  OVER (PARTITION BY rating ORDER BY category_count DESC, category_name) AS rn
      FROM (SELECT f.rating,
                c.name AS category_name,
                COUNT(f.film_id) AS category_count
            FROM film AS f
                     JOIN
            film_category AS fc ON f.film_id = fc.film_id
                     JOIN
            category AS c ON fc.category_id = c.category_id
            GROUP BY f.rating, c.name) AS CategoryCounts) AS RankedCategories
GROUP BY RankedCategories.rating
ORDER BY total_films DESC;