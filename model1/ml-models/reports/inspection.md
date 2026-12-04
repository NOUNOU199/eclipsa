# Globe at Night data inspection

Workspace input: `data\raw\GaN2025.csv`. The local snapshot has 13,402 rows and 17 columns. It is the mixed annual campaign export. 2,992 rows have a reported optional instrument reading and 10,410 are missing it. The label unit is mag/arcsec². Visual limiting magnitude is a separate field. The monitoring-network export instead has `nsb`, `device_code`, and SQM-LE serial fields.

Exact duplicates: 0. Repeated IDs: 0. Invalid coordinates: 0. Invalid UTC timestamps: 0. UTC coverage: 2025-01-01 00:00:00+00:00 through 2025-12-31 13:51:00+00:00. Region labels: 147. Algeria: 7 observations, 7 with a reported SQM.

SQM serials present: 0. Station IDs and structured instrument quality flags are absent. Range among parsed SQM readings: 0.02 to 1e+90. 514 submitted values fall outside the nominal [7, 23] range or fail parsing.

## Column completeness

```text
                   dtype  missing  percent
ID                string        0     0.00
ObsType              str        0     0.00
Latitude         float64        0     0.00
Longitude        float64        0     0.00
Elevation(m)     float64        0     0.00
LocalDate            str        0     0.00
LocalTime            str        0     0.00
UTDate               str        0     0.00
UTTime               str        0     0.00
LimitingMag        int64        0     0.00
SQMReading       float64    10410    77.67
SQMSerial         string    13402   100.00
CloudCover           str        0     0.00
Constellation        str        0     0.00
SkyComment           str     4880    36.41
LocationComment      str     4573    34.12
Country              str        0     0.00
```

## Observation types and cloud categories

```text
          rows
ObsType       
GAN      13402
```

```text
SQMReading       False  True 
CloudCover                   
1/2 of sky        1179    170
1/4 of sky        2272    448
clear             5524   2188
over 1/2 of sky   1435    186
```

## Coordinate ranges

```text
        Latitude  Longitude  Elevation(m)
count  13402.000  13402.000     13402.000
mean      26.434    -49.324       311.194
std       22.641     68.378       564.739
min      -90.000   -160.484     -9198.540
25%       17.985    -92.618        38.440
50%       35.120    -76.887       173.060
75%       40.474      0.000       354.340
max       90.000    177.801      5169.410
```

## Regions

```text
                                      rows  sqm_reported
Country                                                 
United States - Alabama               1923           352
Puerto Rico                           1061           126
United States - Arizona                688           125
United States - Missouri               610           546
Macedonia                              544            17
Uruguay                                537            35
United States - Pennsylvania           460            52
United States - Colorado               420            55
United States - Washington             412            24
United States - California             404            78
Indonesia                              367            26
Croatia                                361             0
Costa Rica                             358            50
Brazil                                 320            20
Japan                                  318             2
United States - Texas                  282           101
United States - Nevada                 263            99
United States - Ohio                   244           136
United States - North Carolina         198            49
United States - Kansas                 196           108
United States - Minnesota              183            20
Germany                                179            27
Spain                                  178            29
United States - Kentucky               166            22
United States - Massachusetts          155            15
United States - New York               147            17
United States - Virginia               145            80
United States - New Jersey             144            27
Australia                              139           113
Italy                                  120            22
Mexico                                 117            91
United States - Maryland                99            40
United States - Florida                 93            34
Czech Republic                          83             0
India                                   75            17
United States - Arkansas                72             5
Chile                                   69            23
United States - Utah                    55            24
Belgium                                 54            14
United States - New Hampshire           52             6
United States - Tennessee               43            15
United Kingdom                          43            25
Canada                                  43            22
Mongolia                                42             9
Bangladesh                              39            10
Hungary                                 35            34
United States - Georgia                 34             9
United States - Connecticut             33             1
Sweden                                  31            18
Portugal                                30             0
United States - Indiana                 29            11
United States - Michigan                29             4
United States - Oregon                  27            14
Israel                                  25             4
United States - Illinois                24             0
United States - Mississippi             23             0
Austria                                 22            17
United States - New Mexico              22            19
France                                  22            12
Bahrain                                 21             0
Colombia                                21             2
United States - Idaho                   20             4
Malaysia                                18            16
Poland                                  18             5
United States - Louisiana               17             2
Philippines                             16             6
Russia                                  16             1
United States - South Carolina          15             2
Turkey                                  15             2
United States - Vermont                 14            12
Venezuela                               14             0
United States - Oklahoma                14             2
Switzerland                             14             9
Nepal                                   14            13
United States - Wisconsin               13             4
New Zealand                             13             1
United States                           12             2
United States - Alaska                  11             3
Ireland                                 10             7
United States - Maine                   10             4
Montenegro                               9             0
United States - Hawaii                   9             0
Bolivia                                  9             0
Bulgaria                                 8             1
China                                    8             2
United States - North Dakota             7             0
Algeria                                  7             7
Egypt                                    7             0
Greece                                   7             0
United States - Rhode Island             7             1
Iran                                     6             4
Netherlands                              6             5
United States - Nebraska                 6             0
Argentina                                5             0
Vietnam                                  5             3
Pakistan                                 5             0
United States - Wyoming                  4             1
United Arab Emirates                     4             2
United States - West Virginia            4             1
Paraguay                                 3             0
Denmark                                  3             0
Kenya                                    3             1
Kazakhstan                               3             0
United States - Montana                  3             3
Northern Mariana Islands                 3             0
United States - Iowa                     3             0
Barbados                                 3             3
Tanzania                                 2             0
Greenland                                2             2
Jordan                                   2             1
Saudi Arabia                             2             2
Singapore                                2             0
Iraq                                     2             0
Dominican Republic                       2             0
South Africa                             2             1
Zimbabwe                                 2             0
United States - South Dakota             2             0
United States - District of Columbia     2             0
Estonia                                  2             0
Aruba                                    1             0
Albania                                  1             0
Afghanistan                              1             0
Antarctica                               1             0
British Indian Ocean Territory           1             1
Bosnia and Herzegovina                   1             0
Angola                                   1             0
Sudan                                    1             0
Côte d'Ivoire                            1             0
El Salvador                              1             0
Ecuador                                  1             0
Ghana                                    1             1
Finland                                  1             0
South Korea                              1             1
Senegal                                  1             0
Romania                                  1             0
Peru                                     1             0
Mali                                     1             0
Madagascar                               1             0
Norfolk Island                           1             0
Kyrgyzstan                               1             0
Malawi                                   1             0
Mauritania                               1             0
Democratic Republic of the Congo         1             1
Taiwan                                   1             0
Ukraine                                  1             0
Thailand                                 1             0
Uzbekistan                               1             0
```

See [the inspection plot](inspection.png) and the workbook for distributions and coordinate coverage.

Sources: [Globe at Night annual campaign](https://globeatnight.org/maps-data/), [monitoring network schema](https://globeatnight.org/gan-mn/), [SQM-L operating range](https://www.unihedron.com/projects/darksky/faqsqml.php).
