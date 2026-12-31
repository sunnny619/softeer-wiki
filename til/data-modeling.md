## 1. 들어가며: 데이터 모델링이란 무엇인가?

**데이터 모델링(Data Modeling)** 은 현실 세계의 복잡한 비즈니스 요구사항과 업무 규칙을 추상화하여, 시스템이 어떤 데이터를 어떻게 수집/연결/저장할지 구조화한 **데이터의 청사진(설계도)** 을 만드는 과정이다.

즉, 데이터를 담을 그릇을 설계하고 그릇 안에 데이터들이 효율적으로 있을 수 있도록 구조화하는 과정을 말한다 


## 2. 모델링에 필요한 개념

1. 엔티티 (Entity / 개체)

- **정의:** 시스템에서 관리하고 저장해야 할 **업무상의 독립적인 대상**입니다. (물리적 테이블로 변환됩니다.)
- **특징:** 반드시 2개 이상의 속성과 2개 이상의 데이터(인스턴스)를 가져야 하며, 업무에서 실제로 쓰여야 합니다.
- **예시:** `회원`, `상품`, `주문`, `결제`

2. 속성 (Attribute)

- **정의:** 엔티티가 가지는 **세부 정보이자 최소 데이터 단위**입니다. (테이블의 컬럼이 됩니다.)
- **특징:** 하나의 속성은 하나의 값만 가져야 하며(원자성), 다른 속성과 겹치지 않는 명확한 의미를 가져야 합니다.
- **예시:** `회원` 엔티티의 `회원ID(PK)`, `이름`, `이메일`, `가입일자`

3. 관계 (Relationship)

- **정의:** 두 엔티티 간의 **업무적인 연관성**을 나타냅니다. (외래키 FK로 연결됩니다.)
- **핵심 요소:**
    - **기수성(Cardinality):** 몇 개씩 연결되는가? (`1:1`, `1:N`, `N:M`)
    - **선택성(Optionality):** 연결이 필수인가(`Mandatory`), 없어도 되는가(`Optional`)?
- **실무 팁:** `N:M`(다대다) 관계는 물리 DB에서 직접 구현할 수 없으므로, 중간에 **교차 엔티티**를 두어 `1:N`과 `M:1`로 풀어내야 합니다. (예: `회원` ↔ `주문` ↔ `상품`)

4. ERD 그리는 법 (Entity-Relationship Diagram)
엔티티, 속성, 관계를 시각화하는 설계도이며, 실무에서는 주로 **까마귀발 표기법(Crow's Foot)**을 사용합니다.

5. **엔티티 도출:** 요구사항에서 핵심 명사를 뽑아 사각형 박스로 그립니다.
6. **식별자(PK) 지정:** 각 엔티티를 유일하게 구분할 기본키(PK)를 박스 상단에 적습니다.
7. **관계 연결 및 기호 표시:** 엔티티 간 선을 긋고 양 끝에 기수성과 선택성을 표시합니다.
    - `|` (작대기): 1개 또는 필수
    - `O` (동그라미): 0개 또는 선택
    - `<` (까마귀발): 여러 개(N)
8. **일반 속성 배치 및 검증:** 나머지 속성을 채우고, 실제 데이터가 들어갔을 때 어색함이 없는지 시뮬레이션합니다.

9. 이상현상 (Anomaly)
설계가 잘못되어 테이블에 **데이터가 중복 저장될 때 발생하는 데이터 불일치 문제**입니다.

- **삽입 이상:** 새 데이터를 넣을 때 불필요한 데이터까지 억지로 같이 넣어야 하는 현상 (예: 수강 과목이 없는 신입생을 등록할 수 없음)
- **갱신 이상:** 중복된 데이터 중 일부만 수정되어 데이터가 서로 모순되는 현상 (예: 학생의 학과가 바뀌었는데 일부 행만 수정됨)
- **삭제 이상:** 특정 데이터를 지웠을 때 유지되어야 할 다른 정보까지 함께 날아가는 현상 (예: 수강 취소 시 학생 정보 자체가 사라짐)

6. 정규화 (Normalization)
위의 **이상현상을 제거하기 위해 중복된 데이터를 분리해 테이블을 쪼개는 과정**입니다.

- **제1정규형 (1NF):** 한 칸(컬럼)에는 하나의 값만 들어가도록 분리합니다. (반복 그룹 제거)
- **제2정규형 (2NF):** 기본키가 여러 컬럼(복합키)일 때, 기본키의 일부에만 종속되는 속성을 별도 테이블로 분리합니다. (부분 함수 종속 제거)
- **제3정규형 (3NF):** 기본키가 아닌 일반 속성끼리 서로 종속되는 경우 별도 테이블로 분리합니다. (이행적 함수 종속 제거)


## 3. 모델링 

## 업무 설명: 대학생 커피챗 서비스

**회원**
1. 사용자는 OAuth로 가입한다. 이름, 이메일, 전화번호, 프로필 사진을 관리한다.
2. 가입 후 멘토 또는 멘티로 등록한다. 멘토와 멘티 모두 파트(FE, BE, PM, 디자인, 모바일)를 선택한다.
3. 멘토는 동아리와 자기소개를 추가로 작성한다. 자기소개는 멘토마다 하나이며 제목, 설명, 질문 답변 2개로 구성된다.
4. 사용자가 탈퇴하면 탈퇴 여부와 탈퇴일시를 기록하고 정보는 남겨 둔다.

**커피챗 신청**

5. 멘토는 커피챗이 가능한 날짜와 시작·종료 시간을 여러 개 등록할 수 있다. 등록하지 않아도 된다.
6. 홈 화면에는 멘토의 기본 정보와 자기소개로 만든 프로필 카드가 표시된다.
7. 멘티는 멘토가 등록한 시간 중 하나를 선택하고 메모를 남겨 커피챗을 신청한다. 등록된 시간이 없는 멘토에게는 신청할 수 없다.
8. 신청은 대기 상태로 시작하며, 멘토가 수락하거나 거절한다. 거절할 때는 정해진 사유 중 하나를 선택해야 한다.

**채팅**

9. 신청이 수락되면 멘토와 멘티가 참여하는 채팅방이 하나 만들어진다.
10. 참여자는 채팅방에서 메시지와 이미지를 주고받는다. 보낸 사람과 보낸 일시가 기록되고, 참여자마다 어디까지 읽었는지 관리한다.

**커피 쿠폰**

11. 운영자는 쿠폰 이벤트를 열고 전체 발급 수량을 정한다.
12. 수락된 커피챗의 멘토가 QR 코드를 띄우면 멘티가 스캔한다. QR 코드는 커피챗 종료 시간부터 1주일이 지나면 만료된다.
13. 스캔 후 카페 직원이 매장 핀번호를 입력하면 쿠폰이 발급된다. 쿠폰 번호와 발급일시가 기록된다.
14. 쿠폰은 커피챗 한 건당 한 번만 발급되고, 멘티 한 명은 이벤트마다 최대 2번 받을 수 있다.
15. 쿠폰이 발급된 커피챗을 매칭 성공으로 본다.

```mermaid
erDiagram
    USER ||..o| MENTOR : "멘토로 등록"
    USER ||..o| MENTEE : "멘티로 등록"
    MENTOR ||..|| INTRODUCTION : "소개한다"
    MENTOR ||..o{ POSSIBLE_DATE : "시간을 등록"
    MENTOR ||..o{ APPLICATION : "신청받는다"
    MENTEE ||..o{ APPLICATION : "신청한다"
    POSSIBLE_DATE ||..o{ APPLICATION : "선택된다"
    APPLICATION ||..o| CHAT_ROOM : "수락되면 생성"
    CHAT_ROOM ||..o{ CHAT_ROOM_USER : "참여"
    USER ||..o{ CHAT_ROOM_USER : "참여"
    CHAT_ROOM ||..o{ CHAT : "포함"
    USER ||..o{ CHAT : "보낸다"
    COUPON_EVENT ||..o{ COUPON_ISSUE : "발급한다"
    APPLICATION ||..o| COUPON_ISSUE : "쿠폰을 받는다"

    USER {
        bigint user_id PK
        string username
        string name
        string email
        string role
        string phone_num
        string picture
        boolean is_deleted
        datetime deleted_at
        bigint user_mentor FK
        bigint user_mentee FK
    }
    MENTOR {
        bigint mentor_id PK
        string part
        string club
        bigint mentor_introduction FK
    }
    MENTEE {
        bigint mentee_id PK
        string part
    }
    INTRODUCTION {
        bigint introduction_id PK
        string title
        string description
        string answer1
        string answer2
    }
    POSSIBLE_DATE {
        bigint possible_date_id PK
        bigint mentor_id FK
        date date
        time start_time
        time end_time
        boolean is_active
    }
    APPLICATION {
        bigint application_id PK
        bigint mentor_id FK
        bigint mentee_id FK
        bigint possible_date_id FK
        string memo
        string application_status
        string reject_reason
    }
    CHAT_ROOM {
        bigint chat_room_id PK
        bigint application_id FK
        datetime created_at
        datetime updated_date
    }
    CHAT_ROOM_USER {
        bigint chat_room_user_id PK
        bigint chat_room_id FK
        bigint user_id FK
        bigint last_read_chat_id
    }
    CHAT {
        bigint chat_id PK
        bigint chat_room_id FK
        bigint sender_id FK
        text message
        datetime created_at
        datetime updated_date
    }
    COUPON_EVENT {
        bigint event_id PK "추가"
        string name
        int max_count
        datetime started_at
    }
    COUPON_ISSUE {
        bigint coupon_issue_id PK "추가"
        bigint event_id FK
        bigint application_id FK, UK
        int coupon_number
        datetime issued_at
    }
```