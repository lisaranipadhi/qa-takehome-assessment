*** Settings ***
Library           SeleniumLibrary    timeout=12 seconds    run_on_failure=NONE
Library           RequestsLibrary
Library           Collections
Library           DateTime
Library           OperatingSystem
Library           String
Test Setup        Open Test Browser
Test Teardown     Close All Browsers
Suite Teardown    Close All Browsers
Test Tags         website

*** Variables ***
${SITE}            https://automationintesting.online
${ROOM_LINKS}      css:#rooms a[href*="/reservation/"]
${SEARCH}          css:#booking button.btn-primary
${FIRST_NAME}      css:input[name="firstname"]
${ROOM_NAME}       ${EMPTY}
${ROOM_ID}         ${NONE}
${WEB_EVIDENCE}    ${OUTPUT DIR}/web

*** Test Cases ***
TC09 Cancel Guest Entry Returns To The Booking Panel
    Click In View    ${ROOM_LINKS}
    Click In View    css:#doReservation
    Wait Until Element Is Visible    ${FIRST_NAME}
    Input Text    ${FIRST_NAME}    Fixture
    Click In View    css:button.btn-secondary
    Wait Until Page Does Not Contain Element    ${FIRST_NAME}
    Wait Until Element Is Visible    css:#doReservation

TC01 Room Cards Expose A Price And Distinct Reservation Destinations
    Wait Until Element Is Visible    ${ROOM_LINKS}
    ${cards}    Get WebElements    css:#rooms .card
    Should Not Be Empty    ${cards}
    ${links}    Create List
    FOR    ${card}    IN    @{cards}
        ${description}    Get Text    ${card}
        Should Match Regexp    ${description}    £[0-9,.]+ per night
        ${link}    Create List    ${card}    css:a[href*="/reservation/"]
        Page Should Contain Element    ${link}    limit=1
        ${url}    Get Element Attribute    ${link}    href
        Append To List    ${links}    ${url}
    END
    List Should Not Contain Duplicates    ${links}

TC15 Owner Room Persists And Its Rate Reaches The Guest Card
    [Tags]    owner
    [Setup]    Open Test Browser    ${SITE}/admin    owner
    [Teardown]    Run Keywords    Remove Test Room    AND    Close All Browsers
    ${suffix}    Generate Random String    8    [LOWER][NUMBERS]
    VAR    ${ROOM_NAME}    Q${suffix}    scope=TEST
    ${row}    Set Variable    css:[data-testid="roomlisting"]:has(#roomName${ROOM_NAME})
    Sign In As Owner
    Input Text    css:#roomName     ${ROOM_NAME}
    Input Text    css:#roomPrice    143
    Select From List By Label    css:#type          Twin
    Select From List By Value    css:#accessible    true
    Select Checkbox    css:#wifiCheckbox
    Click In View    css:#createRoom
    Wait Until Element Is Visible    ${row}
    Reload Page
    Wait Until Element Is Visible    ${row}
    Element Should Contain    ${row}    Twin
    Element Should Contain    ${row}    143
    Element Should Contain    ${row}    true
    ${owner_text}    Get Text    ${row}
    ${room}    Find Test Room
    Should Not Be Equal    ${room}    ${NONE}
    VAR    ${ROOM_ID}    ${room}[roomid]    scope=TEST
    Should Be Equal As Integers    ${room}[roomPrice]    143
    Should Be Equal    ${room}[accessible]    ${TRUE}

    Open Test Browser    ${SITE}    guest
    Wait Until Element Is Visible    ${ROOM_LINKS}
    ${links}    Get WebElements    ${ROOM_LINKS}
    ${preview}    Create List
    FOR    ${link}    IN    @{links}
        ${path}    Get Element Attribute    ${link}    pathname
        Append To List    ${preview}    ${path}
    END
    Click In View    ${SEARCH}
    ${card}    Set Variable    css:#rooms .card:has(a[href*="/reservation/${ROOM_ID}?"])
    Wait Until Element Contains    ${card}    £143 per night
    ${guest_text}    Get Text    ${card}
    ${record}    Create Dictionary    fixture=${ROOM_NAME}    room_id=${ROOM_ID}
    ...    owner_row=${owner_text}    public_card=${guest_text}    default_room_paths=${preview}
    Save Web Evidence    TC15    ${record}

TC30 Availability Results Agree With The Browser Response
    Wait Until Element Is Visible    ${ROOM_LINKS}
    ${selenium}    Get Library Instance    SeleniumLibrary
    ${browser}    Set Variable    ${selenium.driver}
    Call Method    ${browser}    get_log    performance
    Click In View    ${SEARCH}

    # Compare the result of this click with the room links the guest sees.
    ${event}    Wait Until Keyword Succeeds    12s    300ms    Find Search Response    ${browser}
    Should Be Equal As Integers    ${event}[response][status]    200
    ${request}    Create Dictionary    requestId=${event}[requestId]
    ${reply}    Wait Until Keyword Succeeds    6s    300ms    Call Method    ${browser}    execute_cdp_cmd    Network.getResponseBody    ${request}
    ${payload}    Evaluate    json.loads($reply["body"])    modules=json
    ${rooms}    Set Variable    ${payload}[rooms]
    ${expected}    Wait Until Keyword Succeeds    8s    300ms    Check Room Links    ${rooms}

    ${url}    Set Variable    ${event}[response][url]
    ${replay}    GET    ${url}    expected_status=200    timeout=15
    ${actual}    Create List
    FOR    ${room}    IN    @{replay.json()}[rooms]
        ${id}    Convert To String    ${room}[roomid]
        Append To List    ${actual}    ${id}
    END
    Lists Should Be Equal    ${actual}    ${expected}    ignore_order=True
    ${record}    Create Dictionary    url=${url}    method=GET    browser_status=${event}[response][status]
    ...    browser_response=${payload}    displayed_room_ids=${expected}    replay_status=${replay.status_code}    replay_room_ids=${actual}
    Save Web Evidence    TC30    ${record}

TC23 An Earlier Checkout Cannot Produce A Negative Quote
    [Tags]    known-issue
    Wait Until Element Is Visible    css:#booking input
    ${fields}    Get WebElements    css:#booking input
    Click In View    ${fields}[0]
    Click In View    css:button[aria-label="Next Month"]
    Click In View    css:.react-datepicker__day--012:not(.react-datepicker__day--outside-month)
    ${arrival}      Get Value    ${fields}[0]
    ${departure}    Get Value    ${fields}[1]
    ${arrival}      Convert Date    ${arrival}    date_format=%d/%m/%Y    result_format=%Y-%m-%d
    ${departure}    Convert Date    ${departure}    date_format=%d/%m/%Y    result_format=%Y-%m-%d
    IF    $departure >= $arrival    Pass Execution    The picker kept the dates in order.

    Click In View    ${SEARCH}
    ${link}    Set Variable    css:#rooms a[href*="checkin=${arrival}&checkout=${departure}"]
    ${offered}    Run Keyword And Return Status    Wait Until Element Is Visible    ${link}    timeout=5s
    IF    not $offered
        Wait Until Element Is Visible    css:#booking [role=alert], #booking .alert, #booking :invalid
        Pass Execution    The search displayed a validation error.
    END
    Click In View    ${link}
    Wait Until Page Contains    Price Summary
    Page Should Not Contain    £-

TC33 Date Textboxes Expose Their Visible Labels As Accessible Names
    [Tags]    known-issue
    Wait Until Element Is Visible    css:#booking input
    ${fields}    Get WebElements    css:#booking input
    Length Should Be    ${fields}    2
    ${check_in}    ${check_out}    Set Variable    ${fields}
    ${actual}      Create List    ${check_in.accessible_name}    ${check_out.accessible_name}
    ${expected}    Create List    Check In    Check Out
    Lists Should Be Equal    ${actual}    ${expected}

*** Keywords ***
Open Test Browser
    [Arguments]    ${url}=${SITE}    ${alias}=${NONE}
    Open Browser    ${url}    headlesschrome    alias=${alias}
    ...    service=executable_path=r"%{CHROMEDRIVER_PATH=}"
    ...    options=add_argument("--lang=en-GB");set_capability("goog:loggingPrefs", {"performance":"ALL"})
    Set Window Size    1440    1000

Click In View
    [Arguments]    ${locator}
    Wait Until Element Is Visible    ${locator}
    Scroll Element Into View    ${locator}
    Click Element    ${locator}

Sign In As Owner
    Wait Until Element Is Visible    css:#username
    Input Text        css:#username    %{SITE_USER}
    Input Password    css:#password    %{SITE_PASSWORD}
    Click Button      css:#doLogin
    Wait Until Element Is Visible    css:#roomName    timeout=25s

Find Test Room
    ${response}    GET    ${SITE}/ui-api/room    expected_status=200    timeout=15
    ${matches}    Create List
    FOR    ${room}    IN    @{response.json()}[rooms]
        IF    $room["roomName"] == $ROOM_NAME    Append To List    ${matches}    ${room}
    END
    IF    not $matches    RETURN    ${NONE}
    Length Should Be    ${matches}    1    Two rooms have the same test name.
    IF    $ROOM_ID is not None    Should Be Equal    ${matches}[0][roomid]    ${ROOM_ID}
    RETURN    ${matches}[0]

Remove Test Room
    IF    not $ROOM_NAME    RETURN
    Switch Browser    owner
    ${room}    Find Test Room
    IF    $room is None    RETURN
    VAR    ${ROOM_ID}    ${room}[roomid]    scope=TEST
    # Match both the ID and name. Retry once in a fresh session if the room remains.
    ${delete}    Set Variable    css:#room${ROOM_ID}:has(#roomName${ROOM_NAME}) .roomDelete
    Run Keyword And Ignore Error    Click In View    ${delete}
    Run Keyword And Ignore Error    Wait Until Page Does Not Contain Element    ${delete}    timeout=4s
    ${room}    Find Test Room
    IF    $room is not None
        Open Test Browser    ${SITE}/admin
        Sign In As Owner
        Click In View    ${delete}
        Wait Until Page Does Not Contain Element    ${delete}
        ${room}    Find Test Room
    END
    Should Be Equal    ${room}    ${NONE}    Test room still present after cleanup.

Check Room Links
    [Arguments]    ${rooms}
    ${count}    Get Element Count    ${ROOM_LINKS}
    Length Should Be    ${rooms}    ${count}
    ${ids}    Create List
    FOR    ${room}    IN    @{rooms}
        ${id}    Convert To String    ${room}[roomid]
        Page Should Contain Element    css:#rooms a[href*="/reservation/${id}?"]    limit=1
        Append To List    ${ids}    ${id}
    END
    List Should Not Contain Duplicates    ${ids}
    RETURN    ${ids}

Find Search Response
    [Arguments]    ${browser}
    ${log}    Call Method    ${browser}    get_log    performance
    FOR    ${entry}    IN    @{log}
        ${event}    Evaluate    json.loads($entry["message"])["message"]    modules=json
        IF    $event["method"] == "Network.responseReceived"
            ${url}    Set Variable    ${event}[params][response][url]
            IF    $url.startswith($SITE + "/ui-api/room?")    RETURN    ${event}[params]
        END
    END
    Fail    Waiting for the availability response.

Save Web Evidence
    [Arguments]    ${case}    ${data}
    ${time}    Get Current Date    UTC    result_format=%Y-%m-%dT%H:%M:%SZ
    Set To Dictionary    ${data}    utc=${time}
    ${text}    Evaluate    json.dumps($data, indent=2, ensure_ascii=False)    modules=json
    Create File    ${WEB_EVIDENCE}/${case}.json    ${text}${\n}
