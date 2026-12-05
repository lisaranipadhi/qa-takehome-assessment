*** Settings ***
Documentation    Restful-booker API tests. Each test can run on its own.
Library    RequestsLibrary
Library    Collections
Library    String
Suite Teardown    Delete All Sessions
Test Tags    api

*** Variables ***
${BOOKER}    https://restful-booker.herokuapp.com
${MAX_SECONDS}    10

*** Test Cases ***
Create Read Replace Amend And Delete A Booking
    [Documentation]    POST /auth accepts a username and password in JSON. The token it returns
    ...    goes in the token cookie for PUT, PATCH and DELETE. Creating and reading a booking are public.
    [Tags]    chain
    ${login}    Create Dictionary    username=%{BOOKER_USER}    password=%{BOOKER_PASSWORD}
    ${response}    POST    ${BOOKER}/auth    json=${login}    expected_status=200    timeout=15
    Check Response Headers And Time    ${response}
    ${token}    Set Variable    ${response.json()}[token]
    Should Not Be Empty    ${token}
    ${headers}    Create Dictionary    Cookie=token=${token}

    ${suffix}    Generate Random String    12
    ${dates}    Create Dictionary    checkin=2027-04-10    checkout=2027-04-12
    ${booking}    Create Dictionary    firstname=TestGuest    lastname=Fixture${suffix}
    ...    bookingdates=${dates}    totalprice=${240}    depositpaid=${FALSE}    additionalneeds=Quiet room

    ${response}    POST    ${BOOKER}/booking    json=${booking}    expected_status=200    timeout=15
    ${booking_id}    Set Variable    ${response.json()}[bookingid]
    VAR    ${url}    ${BOOKER}/booking/${booking_id}
    TRY
        Check Response Headers And Time    ${response}
        Should Be Equal    ${response.json()}[booking]    ${booking}

        ${response}    GET    ${url}    expected_status=200    timeout=15
        Check Response Headers And Time    ${response}
        Should Be Equal    ${response.json()}    ${booking}

        # PUT sends the whole booking with a new price.
        Set To Dictionary    ${booking}    totalprice=${315}
        ${response}    PUT    ${url}    json=${booking}    headers=${headers}    expected_status=200    timeout=15
        Check Response Headers And Time    ${response}
        Should Be Equal    ${response.json()}    ${booking}

        # PATCH changes only the deposit.
        ${change}    Create Dictionary    depositpaid=${TRUE}
        ${response}    PATCH    ${url}    json=${change}    headers=${headers}    expected_status=200    timeout=15
        Check Response Headers And Time    ${response}
        Set To Dictionary    ${booking}    depositpaid=${TRUE}
        Should Be Equal    ${response.json()}    ${booking}
    FINALLY
        # Read back the saved booking and check it belongs to this test before deleting it.
        ${saved}    GET    ${url}    expected_status=200    timeout=15
        Should Be Equal    ${saved.json()}[lastname]    ${booking}[lastname]
        ${deleted}    DELETE    ${url}    headers=${headers}    expected_status=201    timeout=15
    END
    Check Response Headers And Time    ${saved}
    Should Be Equal    ${saved.json()}    ${booking}
    Check Response Headers And Time    ${deleted}    text/plain
    Should Be Equal    ${deleted.text}    Created
    ${response}    GET    ${url}    expected_status=404    timeout=15
    Check Response Headers And Time    ${response}    text/plain
    Should Be Equal    ${response.text}    Not Found

Login With Missing Or Incorrect Credentials
    [Documentation]    POST /auth returns 200 even when login fails. With an empty JSON object, a wrong
    ...    password or just a valid booking cookie, the JSON contains only the reason and no token.
    ${empty_body}    Create Dictionary
    ${error}    Create Dictionary    reason=Bad credentials
    ${response}    POST    ${BOOKER}/auth    json=${empty_body}    expected_status=200    timeout=15
    Should Be Equal    ${response.json()}    ${error}

    ${login}    Create Dictionary    username=%{BOOKER_USER}    password=%{BOOKER_PASSWORD}
    ${response}    POST    ${BOOKER}/auth    json=${login}    expected_status=200    timeout=15
    ${token}    Set Variable    ${response.json()}[token]
    Should Not Be Empty    ${token}
    ${headers}    Create Dictionary    Cookie=token=${token}
    ${response}    POST    ${BOOKER}/auth    json=${empty_body}    headers=${headers}    expected_status=200    timeout=15
    Should Be Equal    ${response.json()}    ${error}

    Set To Dictionary    ${login}    password=incorrect-test-password
    ${response}    POST    ${BOOKER}/auth    json=${login}    expected_status=200    timeout=15
    Should Be Equal    ${response.json()}    ${error}

Change A One Night Booking With Basic Authentication
    [Documentation]    Create a one-night booking without the optional additionalneeds field.
    ...    PATCH the price with no credentials and with an invalid cookie. Both return 403.
    ...    Read back the original price, then repeat the change with HTTP Basic and check the saved price.
    ${credentials}    Create List    %{BOOKER_USER}    %{BOOKER_PASSWORD}
    Create Session    owner    ${BOOKER}    auth=${credentials}    verify=${TRUE}    timeout=15
    ${suffix}    Generate Random String    12
    ${dates}    Create Dictionary    checkin=2027-04-10    checkout=2027-04-11
    ${booking}    Create Dictionary    firstname=TestGuest    lastname=Fixture${suffix}
    ...    bookingdates=${dates}    totalprice=${240}    depositpaid=${FALSE}
    ${response}    POST    ${BOOKER}/booking    json=${booking}    expected_status=200    timeout=15
    ${booking_id}    Set Variable    ${response.json()}[bookingid]
    VAR    ${path}    /booking/${booking_id}
    TRY
        ${response}    GET    ${BOOKER}${path}    expected_status=200    timeout=15
        Should Be Equal    ${response.json()}    ${booking}
        ${change}    Create Dictionary    totalprice=${195}
        ${response}    PATCH    ${BOOKER}${path}    json=${change}    expected_status=403    timeout=15
        Should Be Equal    ${response.text}    Forbidden
        ${bad_cookie}    Create Dictionary    Cookie=token=invalid
        ${response}    PATCH    ${BOOKER}${path}    json=${change}    headers=${bad_cookie}    expected_status=403    timeout=15
        Should Be Equal    ${response.text}    Forbidden
        ${response}    GET    ${BOOKER}${path}    expected_status=200    timeout=15
        Should Be Equal    ${response.json()}    ${booking}

        ${response}    PATCH On Session    owner    ${path}    json=${change}    expected_status=200
        Set To Dictionary    ${booking}    totalprice=${195}
        Should Be Equal    ${response.json()}    ${booking}
    FINALLY
        ${saved}    GET    ${BOOKER}${path}    expected_status=200    timeout=15
        Should Be Equal    ${saved.json()}[lastname]    ${booking}[lastname]
        DELETE On Session    owner    ${path}    expected_status=201
    END
    Should Be Equal    ${saved.json()}    ${booking}

*** Keywords ***
Check Response Headers And Time
    [Arguments]    ${response}    ${content_type}=application/json
    Should Contain    ${response.headers}[Content-Type]    ${content_type}
    ${seconds}    Set Variable    ${response.elapsed.total_seconds()}
    Should Be True    ${seconds} < ${MAX_SECONDS}    Response took ${seconds}s. Expected under ${MAX_SECONDS}s.
