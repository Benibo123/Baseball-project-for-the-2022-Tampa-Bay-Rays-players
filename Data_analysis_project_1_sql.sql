SELECT * FROM data_analysis_project1_sql.data_analysis_project_1;

SELECT * FROM data_analysis_project1_sql.rayspitching_stats2022;

--Question 1 AVG Pitches Per at Bat Analysis
SELECT AVG(pitch_number) Avgnumofpitchesperbat
FROM data_analysis_project1_sql.data_analysis_project_1;

--1a AVG Pitches Per At Bat (LastPitchRays)
SELECT
	AVG(pitch_number) AS Avgnumofpitchesperbat
FROM data_analysis_project1_sql.data_analysis_project_1;

--1b AVG Pitches Per At Bat Home Vs Away (LastPitchRays) -> Union
SELECT
	'Home' AS Typeofgame,
	AVG(pitch_number) AS Avgnumofpitchesperbat
FROM data_analysis_project1_sql.data_analysis_project_1
WHERE home_team = 'TB'
UNION
SELECT
	'Away' AS Typeofgame,
	AVG(pitch_number) AS Avgnumofpitchesperbat
FROM data_analysis_project1_sql.data_analysis_project_1
WHERE away_team = 'TB';

--1c AVG Pitches Per At Bat Lefty Vs Righty  -> Case Statement 
SELECT
	AVG(CASE WHEN batter_position = 'L' THEN pitch_number END) AS leftyatbats,
	AVG(CASE WHEN batter_position = 'R' THEN pitch_number END) AS Rightyatbats
FROM data_analysis_project1_sql.data_analysis_project_1;

--1d AVG Pitches Per At Bat Lefty Vs Righty Pitcher | Each Away Team -> Partition By
SELECT
    home_team,
    pitcher_position,
    AVG(pitch_number) AS avg_pitch_number
FROM data_analysis_project1_sql.data_analysis_project_1
WHERE away_team = 'TB'
GROUP BY home_team, pitcher_position
ORDER BY home_team, pitcher_position;

--1e Top 3 Most Common Pitch for at bat 1 through 10, and total amounts (LastPitchRays)
WITH totalpitchsequence AS (
    SELECT DISTINCT
        pitch_name,
        pitch_number,
        COUNT(pitch_name) OVER (
            PARTITION BY pitch_name, pitch_number
        ) AS pitchfrequency
    FROM data_analysis_project1_sql.data_analysis_project_1
    WHERE pitch_number < 11
),

pitchfrequencyrankquery AS (
    SELECT 
        pitch_name,
        pitch_number,
        pitchfrequency,
        RANK() OVER (
            PARTITION BY pitch_number 
            ORDER BY pitchfrequency DESC
        ) AS pitchfrequencyranking
    FROM totalpitchsequence
)

SELECT *
FROM pitchfrequencyrankquery
WHERE pitchfrequencyranking < 4;

--1f AVG Pitches Per at Bat Per Pitcher with 20+ Innings | Order in descending (LastPitchRays + RaysPitchingStats)

SELECT 
    RPS.Player, 
    AVG(LPR.pitch_number) AS AVGpitches
FROM data_analysis_project1_sql.data_analysis_project_1 AS LPR
JOIN data_analysis_project1_sql.rayspitching_stats2022 AS RPS 
    ON RPS.pitcher_id = LPR.pitcher
WHERE RPS.IP >= 20
GROUP BY RPS.player
ORDER BY AVG(LPR.pitch_number) DESC;

--Question 2 Last Pitch Analysis

--2a Count of the Last Pitches Thrown in Desc Order (LastPitchRays)

SELECT pitch_name, COUNT(*) timesthrown
FROM data_analysis_project1_sql.data_analysis_project_1
GROUP BY pitch_name
ORDER BY COUNT(*) DESC;

--2b Count of the different last pitches Fastball or Offspeed (LastPitchRays)

SELECT 
	SUM(CASE WHEN pitch_name IN ('4-seam Fastball', 'Cutter')THEN 1 ELSE 0 END) Fastball,
    SUM(CASE WHEN pitch_name NOT IN ('4-seam Fastball', 'Cutter')THEN 1 ELSE 0 END) Offspeed
FROM data_analysis_project1_sql.data_analysis_project_1;

--2c Percentage of the different last pitches Fastball or Offspeed (LastPitchRays)

SELECT 
	100 * SUM(CASE WHEN pitch_name IN ('4-seam Fastball', 'Cutter')THEN 1 ELSE 0 END) / COUNT(*) Fastballpercent,
    100 * SUM(CASE WHEN pitch_name NOT IN ('4-seam Fastball', 'Cutter')THEN 1 ELSE 0 END) / COUNT(*) Offspeedpercent
FROM data_analysis_project1_sql.data_analysis_project_1;

--2d Top 5 Most common last pitch for a Relief Pitcher vs Starting Pitcher (LastPitchRays + RaysPitchingStats)

SELECT 
    RPS.POS, 
    LPR.pitch_name, 
    COUNT(*) AS pitch_count
FROM data_analysis_project1_sql.data_analysis_project_1 AS LPR
JOIN data_analysis_project1_sql.rayspitching_stats2022 AS RPS 
    ON RPS.pitcher_id = LPR.pitcher
GROUP BY 
    RPS.POS, 
    LPR.pitch_name;

--Question 3 Homerun analysis

--3a What pitches have given up the most HRs (LastPitchRays)
SELECT
    pitch_name,
    COUNT(*) AS home_runs
FROM data_analysis_project1_sql.data_analysis_project_1
WHERE events = 'home_run'
GROUP BY pitch_name
ORDER BY home_runs DESC;

--3b Show HRs given up by zone and pitch, show top 5 most common
SELECT
    zone,
    pitch_name,
    COUNT(*) AS HRs
FROM data_analysis_project1_sql.data_analysis_project_1
WHERE events = 'home_run'
GROUP BY
    zone,
    pitch_name
ORDER BY HRs DESC
LIMIT 5;

--3c Show HRs for each count type -> Balls/Strikes + Type of Pitcher
SELECT 
    RPS.POS, 
    LPR.balls,
    LPR.strikes, 
    COUNT(*) AS HRs
FROM data_analysis_project1_sql.data_analysis_project_1 LPR
JOIN data_analysis_project1_sql.rayspitching_stats2022 RPS 
    ON RPS.pitcher_id = LPR.pitcher
WHERE LPR.events = 'home_run'
GROUP BY 
    RPS.POS, 
    LPR.balls,
    LPR.strikes
ORDER BY COUNT(*) DESC;

--3d Show Each Pitchers Most Common count to give up a HR (Min 30 IP)
WITH hrcountpitchers AS (
    SELECT 
        RPS.Name, 
        LPR.balls,
        LPR.strikes, 
        COUNT(*) AS HRs
    FROM data_analysis_project1_sql.data_analysis_project_1 LPR
    JOIN data_analysis_project1_sql.rayspitching_stats2022 RPS 
        ON RPS.pitcher_id = LPR.pitcher
    WHERE 
        LPR.events = 'home_run'
        AND RPS.IP >= 30
    GROUP BY 
        RPS.Name, 
        LPR.balls,
        LPR.strikes
),
hrcountranks AS (
    SELECT 
        hcp.Name, 
        hcp.balls,
        hcp.strikes, 
        hcp.HRs,
        RANK() OVER (
            PARTITION BY hcp.Name 
            ORDER BY hcp.HRs DESC
        ) AS hrrank
    FROM hrcountpitchers hcp
)
SELECT 
    ht.Name, 
    ht.balls, 
    ht.strikes, 
    ht.HRs
FROM hrcountranks ht
WHERE ht.hrrank = 1;

--Question 4 Shane McClanahan

--4a AVG Release speed, spin rate,  strikeouts, most popular zone ONLY USING LastPitchRays
SELECT 
    AVG(LPR.release_speed) AS AvgReleaseSpeed,
    AVG(LPR.release_spin_rate) AS AvgSpinRate,
    SUM(CASE WHEN LPR.events = 'strikeout' THEN 1 ELSE 0 END) AS strikeouts,
    z.zone AS Zone
FROM data_analysis_project1_sql.data_analysis_project_1 LPR
JOIN (
    SELECT 
        pitcher, 
        zone
    FROM data_analysis_project1_sql.data_analysis_project_1
    WHERE player_name = 'McClanahan, Shane'
    GROUP BY pitcher, zone
    ORDER BY COUNT(*) DESC
    LIMIT 1
) z 
    ON z.pitcher = LPR.pitcher
WHERE LPR.player_name = 'McClanahan, Shane'
GROUP BY z.zone;

--4b top pitches for each infield position where total pitches are over 5, rank them
SELECT 
    pitch_name,
    COUNT(*) AS timeshit,
    CASE 
        WHEN hit_location = 5 THEN 'Third'
        WHEN hit_location = 6 THEN 'Short'
        WHEN hit_location = 4 THEN 'Second'
        WHEN hit_location = 3 THEN 'First'
    END AS Position
FROM data_analysis_project1_sql.data_analysis_project_1
WHERE player_name = 'McClanahan, Shane'
  AND hit_location IN (3, 4, 5, 6)
GROUP BY 
    pitch_name,
    CASE 
        WHEN hit_location = 5 THEN 'Third'
        WHEN hit_location = 6 THEN 'Short'
        WHEN hit_location = 4 THEN 'Second'
        WHEN hit_location = 3 THEN 'First'
    END
HAVING COUNT(*) > 4
ORDER BY timeshit DESC;

--4c Show different balls/strikes as well as frequency when someone is on base
SELECT 
    balls, 
    strikes, 
    COUNT(*) AS frequency
FROM data_analysis_project1_sql.data_analysis_project_1
WHERE 
    (on_3b IS NOT NULL 
     OR on_2b IS NOT NULL 
     OR on_1b IS NOT NULL)
    AND player_name = 'McClanahan, Shane'
GROUP BY 
    balls, 
    strikes
ORDER BY COUNT(*) DESC;

--4d What pitch causes the lowest launch speed
SELECT TOP 1 
    pitch_name, 
    AVG(launch_speed * 1.0) AS LaunchSpeed
FROM data_analysis_project1_sql.data_analysis_project_1
WHERE player_name = 'McClanahan, Shane'
GROUP BY pitch_name
ORDER BY AVG(launch_speed * 1.0) DESC;