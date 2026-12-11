// Text copied from the website's /loans guide pages; keep in step with frontend-settledhub.

import 'financial_guide.dart';

const List<FinancialGuide> kFinancialGuides = [
  FinancialGuide(
    path: 'bank-accounts',
    categorySlug: 'uk-bank-accounts',
    title: 'UK Bank Account Guide',
    intro: 'Educational guide only — not a recommendation of any specific bank or product.',
    offersGuidanceRequest: false,
    sections: [
      GuideSection(
        'Documents you may need',
        paragraphs: [],
        bullets: [
          'Passport',
          'BRP, eVisa, or share code if applicable',
          'University enrolment letter',
          'Proof of UK address (requirements vary by bank)',
        ],
      ),
      GuideSection(
        'Common account features',
        paragraphs: [],
        bullets: [
          'Debit card for day-to-day spending',
          'Mobile banking apps',
          'International transfers (fees and FX rates vary)',
          'Overdrafts (optional; understand fees and interest before using)',
        ],
      ),
      GuideSection(
        'Student tips',
        paragraphs: [],
        bullets: [
          'Compare fees for your typical usage (cash deposits, international transfers)',
          'Check international transfer charges if you send money home regularly',
          'Avoid relying on overdrafts unless you understand the costs',
        ],
      ),
    ],
  ),
  FinancialGuide(
    path: 'credit-score',
    categorySlug: 'uk-credit-score',
    title: 'UK Credit Score',
    intro:
        'Use "UK Credit Score" as the main term when thinking about borrowing in the UK. CIBIL is India-specific and is not the primary system here.',
    offersGuidanceRequest: false,
    sections: [
      GuideSection(
        'What is a UK credit score?',
        paragraphs: [
          'A UK credit score is a summary signal lenders use alongside your credit report. It reflects how you have managed credit and certain bills over time.',
        ],
        bullets: [],
      ),
      GuideSection(
        'Why credit history matters in the UK',
        paragraphs: [
          'Landlords, mobile networks, and lenders may check your credit history. A thin file (no UK history yet) is common for new arrivals; you can build it responsibly over time.',
        ],
        bullets: [],
      ),
      GuideSection(
        'Main UK credit reference agencies',
        paragraphs: [
          'The main UK credit reference agencies are Experian, Equifax, and TransUnion. Each may hold slightly different data and scores.',
        ],
        bullets: [],
      ),
      GuideSection(
        'Indian CIBIL vs UK credit score',
        paragraphs: [
          'CIBIL is specific to India. The UK uses its own credit referencing ecosystem. Your Indian score does not automatically transfer — you typically start building a separate UK profile.',
        ],
        bullets: [],
      ),
      GuideSection(
        'How international students can start building credit history',
        paragraphs: [
          'Students often begin with responsible banking, paying utility and mobile bills on time, and using credit products carefully when appropriate.',
        ],
        bullets: [],
      ),
      GuideSection(
        'Actions that may help your UK credit profile',
        paragraphs: [],
        bullets: [
          'Paying bills on time',
          'Keeping correct address details on your accounts',
          'Low credit utilisation (using a small portion of any limit)',
          'Paying card balances on time and in full where possible',
          'Avoiding too many credit applications in a short period',
        ],
      ),
      GuideSection(
        'Actions that can harm your credit profile',
        paragraphs: [],
        bullets: [
          'Missed payments',
          'Too many applications in a short time',
          'High credit usage relative to limits',
          'Incorrect personal details',
          'Ignoring bills or defaulting',
        ],
      ),
    ],
  ),
  FinancialGuide(
    path: 'credit-cards',
    categorySlug: 'credit-cards',
    title: 'Credit Cards for Students',
    intro: 'Educational overview only. We do not guarantee approval for any credit product.',
    offersGuidanceRequest: false,
    sections: [
      GuideSection(
        'What is a credit card?',
        paragraphs: [
          'A credit card lets you borrow up to a set limit to pay for goods and services. You must repay what you borrow according to the agreement, including any interest if you carry a balance.',
        ],
        bullets: [],
      ),
      GuideSection(
        'Debit card vs credit card',
        paragraphs: [
          'A debit card spends money already in your bank account. A credit card borrows from the card issuer up to your limit, then you repay the issuer.',
        ],
        bullets: [],
      ),
      GuideSection(
        'How interest works and what APR means',
        paragraphs: [
          'APR (Annual Percentage Rate) represents the cost of borrowing as an annualised rate, including some fees. If you pay your statement balance in full by the due date, you may avoid interest on purchases — always read your issuer\'s terms.',
        ],
        bullets: [],
      ),
      GuideSection(
        'Minimum payment',
        paragraphs: [
          'The minimum payment is the smallest amount you can pay to keep the account in good standing. Paying only the minimum can cost more in interest and take longer to clear debt. Paying the full balance each month is usually the safest habit if you can afford it.',
        ],
        bullets: [],
      ),
      GuideSection(
        'Potential benefits',
        paragraphs: [],
        bullets: [
          'Build credit history when used responsibly',
          'Emergency backup for short-term cash flow gaps',
          'Some purchase protection benefits (see issuer terms)',
        ],
      ),
      GuideSection(
        'Risks',
        paragraphs: [],
        bullets: [
          'Debt can grow quickly with interest',
          'Missed payments can trigger fees and harm your credit profile',
          'Cash withdrawals on credit cards are often expensive',
        ],
      ),
      GuideSection(
        'Safe usage tips',
        paragraphs: [],
        bullets: [
          'Spend only what you can repay',
          'Pay the full balance monthly where possible',
          'Set reminders for payment dates',
          'Avoid cash withdrawals on credit cards',
          'Do not apply for many cards at once',
        ],
      ),
    ],
  ),
  FinancialGuide(
    path: 'emergency-support',
    categorySlug: 'emergency-support',
    title: 'Emergency Financial Support',
    intro:
        'If you are in urgent need, your university, students\' union, and local charities may be able to help. This page explains common options — it is not an application service.',
    offersGuidanceRequest: true,
    sections: [
      GuideSection(
        'University hardship funds',
        paragraphs: [
          'Many universities offer hardship funds for students facing unexpected financial difficulty. Contact your university\'s student finance or welfare team for criteria and deadlines.',
        ],
        bullets: [],
      ),
      GuideSection(
        'Emergency grants',
        paragraphs: [
          'Some charities and trusts provide one-off grants. Eligibility varies; you will usually need to evidence your situation.',
        ],
        bullets: [],
      ),
      GuideSection(
        'Food banks and local charities',
        paragraphs: [
          'Food banks and community hubs can provide short-term support. Your students\' union can often signpost local services.',
        ],
        bullets: [],
      ),
      GuideSection(
        'Students\' union',
        paragraphs: [
          'Student unions offer advice services and can help you understand options on campus and in your city.',
        ],
        bullets: [],
      ),
    ],
  ),
  FinancialGuide(
    path: 'tax',
    categorySlug: 'income-tax',
    title: 'Income & Tax Guidance',
    intro: 'Educational only — not tax advice.',
    offersGuidanceRequest: false,
    sections: [
      GuideSection(
        'Payslips',
        paragraphs: [
          'A payslip shows gross pay, deductions (tax, National Insurance, pension, etc.), and net pay. Your tax code tells your employer how much tax-free income to apply.',
        ],
        bullets: [],
      ),
      GuideSection(
        'Tax codes (overview)',
        paragraphs: [
          'Tax codes are set by HMRC and can change during the year. If your code looks wrong, you can check your Personal Tax Account or contact HMRC — do not rely on informal sources for personal tax decisions.',
        ],
        bullets: [],
      ),
      GuideSection(
        'National Insurance',
        paragraphs: [
          'National Insurance contributions may be deducted from employment income and fund state benefits and services. Rates and thresholds change — refer to official HMRC guidance.',
        ],
        bullets: [],
      ),
      GuideSection(
        'Part-time work',
        paragraphs: [
          'Part-time income is generally taxable in the usual way through PAYE. Visa conditions may limit working hours — always follow your visa rules.',
        ],
        bullets: [],
      ),
    ],
  ),
  FinancialGuide(
    path: 'discounts',
    categorySlug: 'student-discounts',
    title: 'Student Discounts',
    intro:
        'Ways to save through student discounts and travel cards. No affiliate links in this overview — always compare offers yourself.',
    offersGuidanceRequest: false,
    sections: [
      GuideSection(
        'Student status',
        paragraphs: [
          'Many retailers offer student pricing when you verify status (often through a student ID or approved schemes). Check terms before you pay.',
        ],
        bullets: [],
      ),
      GuideSection(
        'Railcards and transport',
        paragraphs: [
          'Age- and student-based railcards can reduce train fares if they match your travel patterns. Local buses may offer term passes — compare weekly vs monthly costs.',
        ],
        bullets: [],
      ),
      GuideSection(
        'Apps and newsletters',
        paragraphs: [
          'University mailing lists and students\' unions often share legitimate deals. Watch out for scams — if an offer looks too good to be true, verify the source.',
        ],
        bullets: [],
      ),
    ],
  ),
];
